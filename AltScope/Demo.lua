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

local STEPS = {
    { key = "scope", title = "Only tradeable alts count", run = function()
        Say("These are made-up alts. You're Demo Paladin, on a PvE realm, Alliance.")
        ShowRoster()
        Say("Green ones are those you can mail or trade with. Titan Gold, Altoholic, Bagnon and the others count only those.")
    end },
    { key = "modes", title = "Three modes", run = function()
        Say("Pick another choice in the window's \"Which alts the other addons count\" dropdown: the list follows it.")
        ShowRoster()
        Say("For real, a mode change takes effect after /reload. In the tour nothing is saved.")
    end },
    { key = "addons", title = "Works with your alt addons", run = function()
        Say("\"Supported addons\" in the window is real: green with a check when you have the addon and AltScope adapted it, gray when you don't have it.")
        Say("/altscope addons prints the same list in chat; /altscope status shows each one's state.")
    end },
    { key = "switch", title = "Grouped Switch Character menu", run = function()
        Say("In ArkInventory's bag window, Switch Character lists every character, grouped like this:")
        ShowGroups()
        Say("Your own group is open at the top; each other group opens on hover. (ArkInventory only: open it there to see yours.)")
    end },
    { key = "start", title = "Your turn", run = function()
        Say("That's the tour. AltScope already works with the default mode: same ruleset and faction.")
        Say("To change it, type /altscope settings, pick a mode, then /reload. Replay the tour any time: /altscope demo.")
    end },
}
ns.DEMO_STEPS = STEPS

local panel, step, openedWindow, farthest
local function BuildPanel()
    local f = CreateFrame("Frame", "AltScopeTour", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(340, 104)
    f:SetPoint("BOTTOM", 0, 150)
    f:SetFrameStrata("DIALOG")
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32,
            edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    end
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("AltScope tour")
    f.mark = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.mark:SetPoint("LEFT", title, "RIGHT", 8, 0)
    f.mark:SetText("|cffff3333DEMO|r")
    f.count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.count:SetPoint("TOPRIGHT", -16, -15)
    f.heading = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.heading:SetPoint("TOPLEFT", 16, -38)
    f.heading:SetWidth(308)
    f.heading:SetJustifyH("LEFT")
    local function Button(text, x, onClick)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(96, 22)
        b:SetPoint("BOTTOMLEFT", x, 14)
        b:SetText(text)
        b:SetScript("OnClick", onClick)
        return b
    end
    f.back = Button("Back", 16, function() ns.DemoGo(step - 1) end)
    f.next = Button("Next", 122, function() ns.DemoGo(step + 1) end)
    Button("End tour", 228, function() ns.DemoEnd() end)
    return f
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
    panel = panel or BuildPanel()
    panel.mark:SetShown(not ns.demoShots)
    panel.count:SetText(i .. "/" .. #STEPS)
    panel.heading:SetText(STEPS[i].title)
    panel.back:SetEnabled(i > 1)
    panel.next:SetEnabled(i < #STEPS)
    panel:Show()
    ns.OpenOptions()
    Say("|cffffffff" .. i .. "/" .. #STEPS .. " " .. STEPS[i].title .. "|r")
    STEPS[i].run()
end

function ns.DemoEnd()
    if not ns.demo then return end
    ns.demo = nil
    if panel then panel:Hide() end
    if AltScopeOptions and AltScopeOptions:IsShown() then
        if openedWindow then AltScopeOptions:Hide() else ns.RefreshOptions() end
    end
    Say("Tour ended: back to your own alts and settings.")
    ns.Journal("acc-demo-tour", farthest == #STEPS, farthest .. "/" .. #STEPS .. " steps")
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
