-- The demo tour (/altscope demo): made-up alts shown in AltScope's real settings window, one step per
-- feature, with a small tour panel (Back, Next, End tour). While it runs, ns.demo holds the made-up
-- mode, character and alts; the window reads them instead of yours (Options.lua), and the guard
-- (ns.DemoBlocks, Core.lua) refuses any saved setting or another addon's option. Nothing of it is
-- saved: /reload or logging out ends it. Every name here is made up.
local _, ns = ...

local GOLD = 10000 -- copper per gold
local ME = { name = "Demo Paladin", ruleset = "PvE", faction = "Alliance", realm = "Testrealm 1 PvE" }
local ALTS = {
    { "Demo Paladin", "PvE", "Alliance", 1250 },
    { "Sample Mage", "PvE", "Alliance", 840 },
    { "Sample Priest", "PvE", "Alliance", 315 },
    { "Sample Rogue", "PvE", "Horde", 2100 },
    { "Demo Warrior", "PvP", "Alliance", 960 },
    { "Sample Hunter", "PvP", "Horde", 1480 },
}

-- The made-up data the window reads while the tour runs (a fresh copy each time).
function ns.DemoData()
    local chars = {}
    for _, a in ipairs(ALTS) do
        chars[a[1]] = { ruleset = a[2], faction = a[3], gold = a[4] * GOLD,
            realm = "Testrealm " .. (a[2] == "PvE" and "1 PvE" or "2 PvP") }
    end
    return { mode = "faction", me = ME, chars = chars }
end

-- Which made-up alts the real rule (ns.InScopeFor) counts in a mode, and their gold.
function ns.DemoCount(d, mode)
    local n, gold, allGold = 0, 0, 0
    for _, c in pairs(d.chars) do
        allGold = allGold + c.gold
        if ns.InScopeFor(mode, d.me, c.ruleset, c.faction) then n, gold = n + 1, gold + c.gold end
    end
    return n, gold, allGold
end

local function Say(msg) ns.Print("|cffffd100Tour:|r " .. msg) end -- always prints: the player asked
local function Gold(c)
    local g = math.floor(c / GOLD)
    return (BreakUpLargeNumbers and BreakUpLargeNumbers(g) or tostring(g)) .. "g"
end
local function Sorted(chars)
    local names = {}
    for name in pairs(chars) do names[#names + 1] = name end
    table.sort(names)
    return names
end

-- The made-up alts, green when the mode counts them, gray when it leaves them out.
local function ShowRoster()
    local d = ns.demo
    for _, name in ipairs(Sorted(d.chars)) do
        local c = d.chars[name]
        local inScope = ns.InScopeFor(d.mode, d.me, c.ruleset, c.faction)
        print(string.format("   %s%s|r (%s, %s) %s%s", inScope and "|cff33ff99" or "|cff888888", name,
            c.ruleset, c.faction, Gold(c.gold), inScope and "" or " |cff888888- left out|r"))
    end
    local n, gold, allGold = ns.DemoCount(d, d.mode)
    Say(string.format("%s: your alt addons count %d characters and %s, not %s.",
        ns.MODE_TEXT[d.mode], n, Gold(gold), Gold(allGold)))
end

-- Grouped by ruleset and faction, yours first: the order of ArkInventory's Switch Character menu.
local function ShowGroups()
    local d, groups, byKey = ns.demo, {}, {}
    for _, name in ipairs(Sorted(d.chars)) do
        local c = d.chars[name]
        local key = c.ruleset .. " - " .. c.faction
        if not byKey[key] then
            byKey[key] = { label = key, rank = ns.GroupRank(c.ruleset, c.faction, d.me), list = {} }
            groups[#groups + 1] = byKey[key]
        end
        table.insert(byKey[key].list, name)
    end
    table.sort(groups, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        return a.label < b.label
    end)
    for _, g in ipairs(groups) do
        if g.rank == 1 then print("   |cffffd100" .. g.label .. "|r: " .. table.concat(g.list, ", "))
        else print("   " .. g.label .. " (" .. #g.list .. ") |cff888888- opens on hover|r") end
    end
end

-- Each step: its 1-3 lines (shown in the panel and in chat), then what it prints in chat (show).
local STEPS = {
    { key = "scope", title = "Only tradeable alts count", show = ShowRoster, lines = {
        "These are made-up alts. You're Demo Paladin: PvE realm, Alliance.",
        "Green ones in chat are those you can mail or trade with.",
        "Titan Gold, Altoholic, Bagnon and the others count only those." } },
    { key = "modes", title = "Three modes", show = ShowRoster, lines = {
        "Pick another choice in the \"Which alts the other addons count\" dropdown.",
        "The list in chat follows it.",
        "For real, a mode change takes effect after /reload. Here nothing is saved." } },
    { key = "addons", title = "Works with your alt addons", lines = {
        "\"Supported addons\" in the window is real: your own addons.",
        "Green with a check: you have it and AltScope adapted it. Gray: you don't.",
        "/altscope addons prints the same list in chat." } },
    { key = "switch", title = "Grouped Switch Character menu", show = ShowGroups, lines = {
        "ArkInventory's Switch Character menu lists every character, grouped by ruleset and faction.",
        "Your own group is open at the top; each other group opens on hover.",
        "Chat shows the made-up alts grouped that way. In ArkInventory, open the menu to see yours." } },
    { key = "start", title = "Your turn", lines = {
        "That's the tour. AltScope already works with the default: same ruleset and faction.",
        "To change it: /altscope settings, pick a mode, then /reload.",
        "Replay the tour any time: /altscope demo." } },
}
ns.DEMO_STEPS = STEPS

-- The tour panel (wow-mod-dev demo.md section 2): the settings window's frame style, beside its
-- right edge and moving with it (top center when it isn't open), draggable anywhere.
local panel, step, openedWindow, farthest
local function BuildPanel()
    local ok, f = pcall(CreateFrame, "Frame", "AltScopeTour", UIParent, "BasicFrameTemplateWithInset")
    if not ok then f = CreateFrame("Frame", "AltScopeTour", UIParent) end
    f:SetWidth(300)
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() f.dragged = true; f:StartMoving() end)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    if f.CloseButton then f.CloseButton:SetScript("OnClick", function() ns.DemoEnd() end) end
    local title = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if not f.TitleText then title:SetPoint("TOP", 0, -6) end
    title:SetText("AltScope tour")
    f.mark = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.mark:SetPoint("TOPLEFT", 14, -30)
    f.mark:SetText("|cffff3333DEMO|r")
    f.count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.count:SetPoint("TOPRIGHT", -14, -31)
    f.heading = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.heading:SetPoint("TOPLEFT", 14, -50)
    f.heading:SetWidth(272)
    f.heading:SetJustifyH("LEFT")
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.text:SetPoint("TOPLEFT", f.heading, "BOTTOMLEFT", 0, -6)
    f.text:SetWidth(272)
    f.text:SetJustifyH("LEFT")
    f.text:SetSpacing(3)
    local function Button(text, x, onClick)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(86, 22)
        b:SetPoint("BOTTOMLEFT", x, 12)
        b:SetText(text)
        b:SetScript("OnClick", onClick)
        return b
    end
    f.back = Button("Back", 12, function() ns.DemoGo(step - 1) end)
    f.next = Button("Next", 107, function() ns.DemoGo(step + 1) end)
    Button("End tour", 202, function() ns.DemoEnd() end)
    return f
end

local function Place()
    if panel.dragged then return end
    panel:ClearAllPoints()
    if AltScopeOptions and AltScopeOptions:IsShown() then
        panel:SetPoint("TOPLEFT", AltScopeOptions, "TOPRIGHT", 4, 0)
    else
        panel:SetPoint("TOP", UIParent, "TOP", 0, -80)
    end
end

function ns.DemoGo(i)
    if i < 1 or i > #STEPS then return end
    if not ns.demo then
        ns.demo = ns.DemoData()
        ns.demo.SetMode = function(mode)
            ns.demo.mode = mode
            ShowRoster()
        end
        farthest = 0
        openedWindow = not (AltScopeOptions and AltScopeOptions:IsShown())
        Say("Made-up alts in AltScope's own window, marked DEMO. Nothing is saved, and /reload ends it.")
    end
    step = i
    farthest = math.max(farthest, i)
    local s = STEPS[i]
    ns.OpenOptions()
    panel = panel or BuildPanel()
    panel.mark:SetShown(not ns.demoShots)
    panel.count:SetText(i .. "/" .. #STEPS)
    panel.heading:SetText(s.title)
    panel.text:SetText(table.concat(s.lines, "\n"))
    panel:SetHeight(50 + panel.heading:GetStringHeight() + 6 + panel.text:GetStringHeight() + 46)
    panel.back:SetEnabled(i > 1)
    panel.next:SetEnabled(i < #STEPS)
    Place()
    panel:Show()
    Say("|cffffffff" .. i .. "/" .. #STEPS .. " " .. s.title .. "|r")
    for _, line in ipairs(s.lines) do Say(line) end
    if s.show then s.show() end
end

function ns.DemoEnd()
    if not ns.demo then return end
    ns.demo = nil
    if panel then panel:Hide() end
    if AltScopeOptions and AltScopeOptions:IsShown() then
        if openedWindow then AltScopeOptions:Hide() else ns.RefreshOptions() end
    end
    Say("Tour ended: back to your own alts and settings.")
    -- Only a finished tour proves the step: ending early (or jumping between scenarios) is the player's
    -- choice, not a failure, so it writes nothing.
    if farthest == #STEPS then ns.Journal("acc-demo-tour", true, #STEPS .. "/" .. #STEPS .. " steps") end
end

-- /altscope demo [next|back|off|list|<scenario>|shots]
function ns.DemoCommand(arg)
    if arg == "" or arg == "start" then ns.DemoGo(1)
    elseif arg == "next" then if ns.demo then ns.DemoGo(step + 1) else ns.DemoGo(1) end
    elseif arg == "back" then if ns.demo then ns.DemoGo(step - 1) end
    elseif arg == "off" or arg == "end" or arg == "stop" then ns.DemoEnd()
    elseif arg == "shots" then
        if ns.DemoShotsToggle then ns.DemoShotsToggle() else ns.Print("Screenshot mode is only in dev builds.") end
    elseif arg == "list" then
        for i, s in ipairs(STEPS) do ns.Print(i .. ". " .. s.key .. " - " .. s.title) end
    else
        for i, s in ipairs(STEPS) do
            if s.key == arg then ns.DemoGo(i) return end
        end
        ns.Print("/altscope demo, then next, back, off, list, or a step: scope, modes, addons, switch, start")
    end
end
