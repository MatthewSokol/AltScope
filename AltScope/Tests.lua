-- Self-tests (/altscope test, and quietly at login for the test journal). They never change settings
-- or saved data. Returns the passed and failed counts.
local _, ns = ...

function ns.RunTests(quiet)
    local pass, fail = 0, 0
    local function check(name, got, want)
        if got == want then pass = pass + 1
        else fail = fail + 1; if not quiet then ns.Print("|cffff5555FAIL|r " .. name .. ": got " .. tostring(got) .. ", want " .. tostring(want)) end end
    end

    check("parse PvE", ns.ParseRuleset("Testrealm 3 PvE"), "PvE")
    check("parse PvP", ns.ParseRuleset("Testrealm 4 PvP"), "PvP")
    check("parse no spaces", ns.ParseRuleset("Testrealm4PvP"), "PvP")
    check("parse RPPvP", ns.ParseRuleset("Testrealm RPPvP"), "RPPvP")
    check("parse blank", ns.ParseRuleset(""), nil)
    check("parse no suffix", ns.ParseRuleset("Testrealm"), nil)

    local savedMode, savedMe = ns.Mode, ns.me
    ns.me = { name = "Aldren Brightwater", ruleset = "PvE", faction = "Horde" }
    ns.Mode = function() return "ruleset" end
    check("ruleset: same", ns.InScope("PvE", "Alliance"), true)
    check("ruleset: other", ns.InScope("PvP", "Horde"), false)
    check("ruleset: unknown", ns.InScope(nil, "Horde"), false)
    check("ruleset: realms", ns.SameRuleset("Testrealm 1 PvE", "Testrealm 3 PvE"), true)
    check("ruleset: blank realm", ns.SameRuleset("", "Testrealm 3 PvE"), false)
    ns.Mode = function() return "faction" end
    check("faction: same", ns.InScope("PvE", "Horde"), true)
    check("faction: other faction", ns.InScope("PvE", "Alliance"), false)
    ns.Mode = function() return "none" end
    check("none: other", ns.InScope("PvP", "Alliance"), true)
    ns.Mode, ns.me = savedMode, savedMe

    -- The demo: its made-up alts go through the real rule, and its guard refuses saved settings.
    local d = ns.DemoData()
    check("demo: faction mode counts 3", (ns.DemoCount(d, "faction")), 3)
    check("demo: ruleset mode counts 4", (ns.DemoCount(d, "ruleset")), 4)
    check("demo: every character counts 6", (ns.DemoCount(d, "none")), 6)
    local savedDemo, savedDB = ns.demo, AltScopeDB and { mode = AltScopeDB.mode, chatLog = AltScopeDB.chatLog }
    ns.demo = { quiet = true }
    check("demo: guard refuses a mode change", ns.SetMode(ns.Mode() == "none" and "faction" or "none"), false)
    check("demo: guard refuses chat logging", ns.SetChatLevel(ns.ChatLevel() == "off" and "basic" or "off"), false)
    ns.demo = savedDemo
    if savedDB then
        check("demo: mode unchanged", AltScopeDB.mode, savedDB.mode)
        check("demo: chat logging unchanged", AltScopeDB.chatLog, savedDB.chatLog)
    end

    -- What's new: the highlights table, and which versions an upgrade shows.
    local tableOk, prev = true, nil
    for _, e in ipairs(ns.WhatsNew) do
        if not tostring(e.v):match("^%d+%.%d+%.%d+$") or (prev and not ns.VersionNewer(prev, e.v)) then tableOk = false end
        for _, line in ipairs(e) do if #line > 90 then tableOk = false end end
        prev = e.v
    end
    check("whatsnew: versions valid, newest first, short lines", tableOk, true)
    local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local tocV = meta and meta("AltScope", "Version") or ""
    if not ns.IsDevBuild(tocV) and ns.WhatsNew[1] then
        check("whatsnew: newest not newer than the TOC", ns.VersionNewer(ns.WhatsNew[1].v, tocV), false)
    end
    check("whatsnew: newer", ns.VersionNewer("1.10.0", "1.9.2"), true)
    check("whatsnew: same is not newer", ns.VersionNewer("1.1.0", "v1.1.0-3-gabc1234"), false)
    local since = ns.WhatsNewSince("0.0.0", ns.WhatsNew[1] and ns.WhatsNew[1].v)
    check("whatsnew: an upgrade shows the highlights", #since > 0, ns.WhatsNew[1] ~= nil)
    check("whatsnew: nothing past the running version", #ns.WhatsNewSince("0.0.0", "0.0.1"), 0)

    check("client: debugstack", type(debugstack), "function")
    check("client: C_GameRules", type(C_GameRules), "table")
    check("client: game ruleset", ns.GameRuleset() ~= nil, true)

    -- Our short commands belong to no other addon and no Blizzard command (both register the same way).
    local taken
    for key in pairs(SlashCmdList) do
        for i = 1, 20 do
            local cmd = _G["SLASH_" .. key .. i]
            if cmd == nil then break end
            if key ~= "ALTSCOPE" and (cmd:lower() == "/as" or cmd:lower() == "/ascope") then taken = key end
        end
    end
    check("client: /as and /ascope are ours alone", taken, nil)

    -- Dev builds: only a clean X.Y.Z (or vX.Y.Z) is a release.
    for _, v in ipairs({ "1.2.0", "v1.2.0" }) do check("release build: " .. v, ns.IsDevBuild(v), false) end
    for _, v in ipairs({ "v1.2.0-3-gabc1234", "v1.2.0-dirty", "abc1234", "candidate/v1.2.0", "dev", "",
        "@project-version@", "0.1.0-beta1" }) do
        check("dev build: '" .. v .. "'", ns.IsDevBuild(v), true)
    end
    -- The one-time chat logging upgrade, on throwaway tables.
    local function migrated(db, fresh, dev) ns.MigrateChatLevel(db, fresh, dev); return db.chatLog end
    check("log upgrade: existing dev install keeps basic", migrated({}, false, true), "basic")
    check("log upgrade: fresh install stays off", migrated({}, true, true), nil)
    check("log upgrade: release build stays off", migrated({}, false, false), nil)
    check("log upgrade: saved choice kept", migrated({ chatLog = "verbose" }, false, true), "verbose")
    check("log upgrade: runs once", migrated({ chatLogMigrated = true }, false, true), nil)

    -- The other ways to open the settings, where the client has them.
    if Settings and Settings.RegisterCanvasLayoutCategory or InterfaceOptions_AddCategory then
        check("entry: Esc > Options page registered", ns.optionsCategory ~= nil, true)
    end
    if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
        check("entry: addon compartment entry registered", ns.compartmentEntry, true)
    end

    -- The bare command, help and an unknown word, through the slash handler (lines collected, not printed).
    if ns.HandleSlash then
        local function run(msg) local got = {}; ns.HandleSlash(msg, function(l) got[#got + 1] = l end); return got end
        local bare, help, unknown = run(""), run("help"), run("wibble")
        check("slash: bare ends with where help is", (bare[#bare] or ""):find("/altscope help", 1, true) ~= nil, true)
        check("slash: help lists the commands", #help >= 6 and help[1]:find("/altscope", 1, true) == 1, true)
        check("slash: ? is help", #run("?"), #help)
        check("slash: unknown word is one line", #unknown == 1
            and unknown[1] == "Unknown command 'wibble': /altscope help lists them.", true)
    end

    if not quiet then ns.Print(string.format("Self-tests: %d passed, %d failed", pass, fail)) end
    return pass, fail
end
