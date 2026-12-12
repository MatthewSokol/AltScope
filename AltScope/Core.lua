-- AltScope core: which of your characters can actually trade with the one you're playing.
-- On WoW Forever a character on a PvP realm can't mail or trade with one on a PvE realm, and
-- Horde and Alliance only meet at the neutral auction house. AltScope decides, for the other
-- addons it adapts (Adapters.lua), which alts count: all of them, the same ruleset, or the same
-- ruleset and faction.
local ADDON_NAME, ns = ...
_G.AltScope = ns -- for /dump and other tools; not an API

ns.MODES = { "none", "ruleset", "faction" }
ns.MODE_TEXT = {
    none = "Every character",
    ruleset = "Same ruleset",
    faction = "Same ruleset and faction",
}
ns.MODE_HELP = {
    none = "Count every character, as the other addons do on their own.",
    ruleset = "Leave out characters on another ruleset (PvE vs PvP). Both factions count.",
    faction = "Leave out other rulesets and the other faction.",
}

function ns.Print(msg) print("|cff33ff99AltScope|r: " .. msg) end

-- Chat logging: off, basic or verbose (/altscope log, the settings dropdown). It limits routine
-- lines only: warnings, status and replies to commands always print. Only an explicit choice is
-- saved, and the default is off on every build (a dev build only adds verbose to the dropdown).
local LOG_LEVEL = { off = 0, basic = 1, verbose = 2 }
ns.LOG_NAMES = { "off", "basic", "verbose" }
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
-- Only a clean release version (1.2.0 or v1.2.0) is a release. Anything else is a dev build:
-- git describe output, a bare hash, candidate/..., dev, a -beta suffix, "" or @project-version@.
function ns.IsDevBuild(v)
    if v == nil then
        if GetMeta and GetMeta(ADDON_NAME, "X-Dev-Build") then return true end
        v = (GetMeta and GetMeta(ADDON_NAME, "Version")) or ""
    end
    return v:match("^v?%d+%.%d+%.%d+$") == nil
end
-- Once: an existing dev install that showed basic under the old dev-build default, with no saved
-- choice, keeps basic. A fresh install (no saved data at load) starts at off. Never runs again.
function ns.MigrateChatLevel(db, fresh, dev)
    if db.chatLogMigrated then return end
    if not fresh and db.chatLog == nil and dev then db.chatLog = "basic" end
    db.chatLogMigrated = true
end
function ns.ChatLevel()
    local v = AltScopeDB and AltScopeDB.chatLog
    if LOG_LEVEL[v] then return v end
    return "off"
end
function ns.SetChatLevel(level)
    if not LOG_LEVEL[level] or ns.DemoBlocks() then return false end
    AltScopeDB.chatLog = level
    return true
end
function ns.Log(level, msg)
    if LOG_LEVEL[ns.ChatLevel()] >= LOG_LEVEL[level] then ns.Print(msg) end
end

-- Rulesets. A realm name ends in its ruleset ("Testrealm 3 PvE"); names with the spaces removed
-- ("Testrealm3PvE") work too. Longest suffix first, so "RPPvP" isn't read as "PvP".
local SUFFIXES = { { "RPPVP", "RPPvP" }, { "HARDCORE", "HC" }, { "PVP", "PvP" }, { "PVE", "PvE" },
    { "RP", "RP" }, { "HC", "HC" } }
function ns.NormRealm(realm) return realm and (realm:gsub("[%s%-]", "")) or "" end
function ns.ParseRuleset(realm)
    local up = ns.NormRealm(realm):upper()
    if up == "" then return nil end
    for _, s in ipairs(SUFFIXES) do
        if up:sub(-#s[1]) == s[1] then return s[2] end
    end
    return nil
end
-- What the game says about the realm you're on (the same rules Syndicator reads).
function ns.GameRuleset()
    if not (C_GameRules and Enum and Enum.GameRule and C_GameRules.IsGameRuleActive) then return nil end
    local on = function(rule) return rule and C_GameRules.IsGameRuleActive(rule) end
    local pvp, rp = on(Enum.GameRule.PvPRuleset), on(Enum.GameRule.RPRuleset)
    if pvp and rp then return "RPPvP" elseif pvp then return "PvP" elseif rp then return "RP"
    elseif on(Enum.GameRule.HardcoreRuleset) then return "HC" end
    return "PvE"
end
-- A realm's ruleset: learned at login first, then read from the name. nil when unknown (for
-- example the blank realm some addons saved when the game hadn't named the realm yet).
function ns.RealmRuleset(realm)
    local key = ns.NormRealm(realm)
    if key == "" then return nil end
    local learned = AltScopeDB and AltScopeDB.realms and AltScopeDB.realms[key]
    return learned or ns.ParseRuleset(key)
end
function ns.CharRuleset(name)
    local c = name and AltScopeDB and AltScopeDB.chars[name]
    return c and c.ruleset
end
function ns.CharFaction(name)
    local c = name and AltScopeDB and AltScopeDB.chars[name]
    return c and c.faction
end

ns.me = {} -- name, ruleset, faction, realm of the character you're playing (set at login)
function ns.Mode() return (AltScopeDB and AltScopeDB.mode) or "faction" end

-- The one question every adapter asks. Unknown rulesets are left out unless the mode is "none".
-- InScopeFor answers it for any mode and character; the demo asks it about its made-up alts.
function ns.InScopeFor(mode, me, ruleset, faction)
    if mode == "none" then return true end
    local mine = me.ruleset or ns.GameRuleset()
    if not ruleset or ruleset ~= mine then return false end
    if mode == "faction" and faction and faction ~= "" and faction ~= me.faction then return false end
    return true
end
function ns.InScope(ruleset, faction) return ns.InScopeFor(ns.Mode(), ns.me, ruleset, faction) end

-- The demo's guard (Demo.lua): while the tour runs, nothing changes a saved setting or another
-- addon's options. Every such change starts in SetMode, SetChatLevel or ApplyAll, and they ask this.
function ns.DemoBlocks(quiet)
    if not ns.demo then return false end
    if not quiet and not ns.demo.quiet then ns.Print("Not in demo mode. /altscope demo off ends the tour.") end
    return true
end
-- Where a ruleset-and-faction group sorts in a grouped character list (ArkInventory's Switch
-- Character menu, the demo): yours first, then your ruleset's other faction, other rulesets, unknown.
function ns.GroupRank(ruleset, faction, me)
    if ruleset == me.ruleset then return faction == me.faction and 1 or 2 end
    return ruleset == "?" and 4 or 3
end
function ns.SameRuleset(realmA, realmB)
    if ns.Mode() == "none" then return true end
    local a, b = ns.RealmRuleset(realmA), ns.RealmRuleset(realmB)
    return a ~= nil and a == b
end

local function Remember(name, ruleset, faction, realm)
    if not name or name == "" or not ruleset then return end
    local c = AltScopeDB.chars[name] or {}
    c.ruleset, c.faction = ruleset, faction or c.faction
    if realm and realm ~= "" then c.realm = realm end
    AltScopeDB.chars[name] = c
end
-- Fill in characters AltScope hasn't seen log in, from what other addons already saved.
function ns.Seed()
    local syn = _G.SYNDICATOR_DATA and SYNDICATOR_DATA.Characters
    if type(syn) == "table" then
        for key, d in pairs(syn) do
            local name, rs = key:match("^(.+)%-([^%-]+)$")
            local det = type(d) == "table" and d.details or {}
            rs = ns.ParseRuleset(det.realmNormalized or rs or "")
            if name and rs and not AltScopeDB.chars[name] then Remember(name, rs, det.faction) end
        end
    end
    local titan = _G.TitanSettings and TitanSettings.Players
    if type(titan) == "table" then
        for key, d in pairs(titan) do
            local name, realm = key:match("^(.+)@(.*)$")
            local info = type(d) == "table" and d.Info or {}
            local rs = ns.RealmRuleset(realm)
            if name and rs and not AltScopeDB.chars[name] then Remember(name, rs, info.faction, realm) end
        end
    end
end

local function Login()
    local name, surname = UnitName("player")
    local sep = (Constants and Constants.CharacterNameSeparatorConsts
        and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR) or " "
    if surname and surname ~= "" then name = name .. sep .. surname end
    local realm = GetRealmName() or ""
    local ruleset = ns.GameRuleset() or ns.ParseRuleset(realm)
    ns.me = { name = name, ruleset = ruleset, faction = UnitFactionGroup("player"), realm = realm }
    if realm ~= "" and ruleset then AltScopeDB.realms[ns.NormRealm(realm)] = ruleset end
    Remember(name, ruleset, ns.me.faction, realm)
    ns.Seed()
end

-- Changing the mode re-applies each addon's own settings (Adapters.lua) and needs a /reload for
-- the addons that read their realm lists once at load.
function ns.SetMode(mode)
    if not ns.MODE_TEXT[mode] or ns.DemoBlocks() then return false end
    AltScopeDB.mode = mode
    if ns.ApplyAll then ns.ApplyAll(true) end
    return true
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" and arg == ADDON_NAME then
        local fresh = AltScopeDB == nil
        ns.freshInstall = fresh -- for the Welcome popup (WhatsNew.lua)
        AltScopeDB = AltScopeDB or {}
        ns.MigrateChatLevel(AltScopeDB, fresh, ns.IsDevBuild())
        AltScopeDB.chars = AltScopeDB.chars or {}
        AltScopeDB.realms = AltScopeDB.realms or {}
        AltScopeDB.applied = AltScopeDB.applied or {}
    elseif event == "PLAYER_LOGIN" then
        Login()
        if ns.OnLogin then ns.OnLogin() end
    end
end)
