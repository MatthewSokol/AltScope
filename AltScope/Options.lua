-- Settings window (/altscope settings) and the slash command.
local _, ns = ...

-- What the window shows: your real mode, character and alts, or the demo's made-up ones while the
-- tour runs (Demo.lua). The window reads them only through these three.
local function CurMode() return ns.demo and ns.demo.mode or ns.Mode() end
local function CurMe() return ns.demo and ns.demo.me or ns.me end
local function CurChars() return ns.demo and ns.demo.chars or AltScopeDB.chars end

local function Counts()
    local by, total = {}, 0
    for _, c in pairs(CurChars()) do
        total = total + 1
        by[c.ruleset] = (by[c.ruleset] or 0) + 1
    end
    local parts = {}
    for rs, n in pairs(by) do parts[#parts + 1] = n .. " " .. rs end
    table.sort(parts)
    return total, table.concat(parts, ", ")
end

-- The supported addons, the same way as the author's other addons show theirs: green with the
-- addon's own icon and a check when it's loaded and adapted, white with its icon when it's installed
-- but turned off, gray with a gray dot when it isn't installed, red when AltScope can't adapt it.
local CHECK, NO_ICON, MISSING = "Interface\\RaidFrame\\ReadyCheck-Ready", "Interface\\Icons\\INV_Misc_QuestionMark",
    "Interface\\COMMON\\Indicator-Gray"
local function Tex(path) return "|T" .. path .. ":16:16|t" end
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local IsLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
local function Meta(folder, key)
    if not GetMeta then return nil end
    local ok, value = pcall(GetMeta, folder, key)
    return ok and value ~= "" and value or nil
end
function ns.SupportedLines()
    local out = {}
    for _, a in ipairs(ns.adapters) do
        if not a.unsupported then
            local folder = a.display or a.addon
            local icon = Meta(folder, "IconTexture") or NO_ICON
            local note = a.note and (" |cffbbbbbb- " .. a.note .. "|r") or ""
            if IsLoaded(folder) and (a.problem or (a.hook and IsLoaded(a.addon) and not a.hooked)) then
                out[#out + 1] = Tex(icon) .. " |cffff5555" .. a.label .. "|r - " .. ns.Status(a)
            elseif IsLoaded(folder) then
                out[#out + 1] = Tex(icon) .. " |cff33ff99" .. a.label .. "|r " .. Tex(CHECK) .. note
            elseif Meta(folder, "Title") then
                out[#out + 1] = Tex(icon) .. " " .. a.label .. " |cffbbbbbb(installed, turned off)|r"
            else
                out[#out + 1] = Tex(MISSING) .. " |cffbbbbbb" .. a.label .. "|r"
            end
        end
    end
    return out
end

local function StatusLines(withAdapters)
    local lines = {}
    lines[#lines + 1] = "Mode: |cffffff00" .. ns.MODE_TEXT[CurMode()] .. "|r (you: "
        .. tostring(CurMe().ruleset) .. ", " .. tostring(CurMe().faction) .. ")"
    local total, split = Counts()
    lines[#lines + 1] = "Characters known: " .. total .. (split ~= "" and (" (" .. split .. ")") or "")
    if withAdapters then
        for _, a in ipairs(ns.adapters) do lines[#lines + 1] = a.label .. ": " .. ns.Status(a) end
    end
    return lines
end

local function ChooseMode(mode)
    if ns.demo and ns.MODE_TEXT[mode] then -- the tour's own mode, in memory only
        ns.demo.SetMode(mode)
        if ns.RefreshOptions then ns.RefreshOptions() end
        return true
    end
    if not ns.SetMode(mode) then return false end
    ns.Print("Mode: " .. ns.MODE_TEXT[mode] .. ". Type /reload to apply it everywhere.")
    if ns.RefreshOptions then ns.RefreshOptions() end
    return true
end

-- A dropdown (UIDropDownMenu) with the current choice ticked and a tooltip per option.
local function Dropdown(parent, name, x, y, values, textOf, helpOf, get, set)
    if not UIDropDownMenu_Initialize then return nil end
    local dd = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", x, y)
    UIDropDownMenu_SetWidth(dd, 190)
    UIDropDownMenu_Initialize(dd, function()
        for _, v in ipairs(values()) do
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.value, info.checked = textOf(v), v, get() == v
            if helpOf then info.tooltipTitle, info.tooltipText, info.tooltipOnButton = textOf(v), helpOf(v), true end
            info.func = function() set(v); UIDropDownMenu_SetText(dd, textOf(get())) end
            UIDropDownMenu_AddButton(info)
        end
    end)
    UIDropDownMenu_SetText(dd, textOf(get()))
    return dd
end

local panel
local function BuildPanel()
    local ok, f = pcall(CreateFrame, "Frame", "AltScopeOptions", UIParent, "BasicFrameTemplateWithInset")
    if not ok then
        f = CreateFrame("Frame", "AltScopeOptions", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        if f.SetBackdrop then
            f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
                edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32,
                edgeSize = 32, insets = { left = 8, right = 8, top = 8, bottom = 8 } })
        end
    end
    f:SetSize(380, 470)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "AltScopeOptions") -- Escape closes it
    local title = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if not f.TitleText then title:SetPoint("TOP", 0, -6) end
    title:SetText("AltScope")
    -- The DEMO marker: on while the tour runs, so its made-up alts are never taken for yours.
    local demoMark = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    demoMark:SetPoint("TOPRIGHT", -16, -30)
    demoMark:SetText("|cffff3333DEMO|r")
    if not f.CloseButton then
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 2, 2)
    end

    local function Label(text, y)
        local l = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        l:SetPoint("TOPLEFT", 16, y)
        l:SetText(text)
    end
    Label("Which alts the other addons count", -34)
    local modeDD = Dropdown(f, "AltScopeModeDropDown", 0, -50, function() return ns.MODES end,
        function(v) return ns.MODE_TEXT[v] end, function(v) return ns.MODE_HELP[v] end,
        CurMode, ChooseMode)

    Label("Chat logging", -88)
    local logDD = Dropdown(f, "AltScopeLogDropDown", 0, -104, function()
            local list = { "off", "basic" }
            if ns.IsDevBuild() or ns.ChatLevel() == "verbose" then list[3] = "verbose" end
            return list
        end, function(v) return v:sub(1, 1):upper() .. v:sub(2) end, nil,
        ns.ChatLevel, function(v) ns.SetChatLevel(v) end)

    local status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetPoint("TOPLEFT", 16, -144)
    status:SetWidth(348)
    status:SetJustifyH("LEFT")
    status:SetSpacing(3)

    function ns.RefreshOptions()
        demoMark:SetShown(ns.demo ~= nil and not ns.demoShots)
        if modeDD then UIDropDownMenu_SetText(modeDD, ns.MODE_TEXT[CurMode()]) end
        if logDD then UIDropDownMenu_SetText(logDD, ns.ChatLevel():sub(1, 1):upper() .. ns.ChatLevel():sub(2)) end
        status:SetText(table.concat(StatusLines(), "\n") .. "\nA mode change takes effect after /reload.\n\n"
            .. "|cffffd100Supported addons|r\n" .. table.concat(ns.SupportedLines(), "\n"))
        ns.JournalOnce("acc-supported", true, #ns.SupportedLines() .. " addons")
    end
    f:SetScript("OnShow", function()
        ns.RefreshOptions()
        ns.JournalOnce("acc-settings", true)
    end)
    f:Hide()
    return f
end

function ns.OpenOptions()
    panel = panel or BuildPanel()
    panel:Show()
    ns.RefreshOptions()
end

local HELP = {
    "/altscope demo - a two-minute tour of every feature, with made-up alts",
    "/altscope whatsnew - what's new in this version",
    "/altscope mode none||ruleset||faction - which alts count (or use the settings window)",
    "/altscope status - mode and each adapted addon",
    "/altscope addons - the supported addons (also in the settings window)",
    "/altscope settings - open the settings window (also: options, Esc > Options > AddOns, the addon compartment)",
    "/altscope log off||basic||verbose - chat logging",
    "/altscope test - run the self-tests",
    "/altscope help - this list (also: ?)",
    "/as and /ascope work too, for example /as settings",
}

-- The slash command. `out` receives each line (default: chat); the self-tests pass their own to check
-- the bare command, help and an unknown word without printing anything.
function ns.HandleSlash(msg, out)
    local say = out or ns.Print
    local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(%S*)")
    if cmd == "" then -- bare: a status check, then where the commands are
        for _, l in ipairs(StatusLines(true)) do say(l) end
        say("/altscope help lists the commands; /altscope settings opens the settings.")
    elseif cmd == "help" or cmd == "?" then
        for _, l in ipairs(HELP) do say(l) end
        if not out then ns.JournalOnce("sm-help", true) end
    elseif cmd == "mode" then
        if not ChooseMode(arg) then say("Modes: none, ruleset, faction") end
    elseif cmd == "none" or cmd == "ruleset" or cmd == "faction" then
        ChooseMode(cmd)
    elseif cmd == "status" then
        for _, l in ipairs(StatusLines(true)) do say(l) end
    elseif cmd == "addons" then
        say("Supported addons:")
        for _, l in ipairs(ns.SupportedLines()) do (out or print)("  " .. l) end
        if not out then ns.JournalOnce("acc-supported", true, #ns.SupportedLines() .. " addons") end
    elseif cmd == "settings" or cmd == "options" or cmd == "config" then
        ns.OpenOptions()
    elseif cmd == "log" then
        if ns.SetChatLevel(arg) then say("Chat logging: " .. arg)
        else say("Chat logging is " .. ns.ChatLevel() .. ". Choose off, basic or verbose.") end
    elseif cmd == "demo" or cmd == "tour" then
        ns.DemoCommand(arg)
    elseif cmd == "whatsnew" or cmd == "news" then
        ns.WhatsNewCommand()
    elseif cmd == "test" then
        if ns.RunTests then ns.RunTests() end
    else
        say(("Unknown command '%s': /altscope help lists them."):format(cmd))
    end
end

SLASH_ALTSCOPE1 = "/altscope"
SLASH_ALTSCOPE2 = "/ascope"
SLASH_ALTSCOPE3 = "/as"
SlashCmdList.ALTSCOPE = function(msg) ns.HandleSlash(msg) end
