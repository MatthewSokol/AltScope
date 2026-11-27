-- Settings window (/altscope settings) and the slash command.
local _, ns = ...

local function Counts()
    local by, total = {}, 0
    for _, c in pairs(AltScopeDB.chars) do
        total = total + 1
        by[c.ruleset] = (by[c.ruleset] or 0) + 1
    end
    local parts = {}
    for rs, n in pairs(by) do parts[#parts + 1] = n .. " " .. rs end
    table.sort(parts)
    return total, table.concat(parts, ", ")
end

local function StatusLines()
    local lines = {}
    lines[#lines + 1] = "Mode: |cffffff00" .. ns.MODE_TEXT[ns.Mode()] .. "|r (you: "
        .. tostring(ns.me.ruleset) .. ", " .. tostring(ns.me.faction) .. ")"
    local total, split = Counts()
    lines[#lines + 1] = "Characters known: " .. total .. (split ~= "" and (" (" .. split .. ")") or "")
    for _, a in ipairs(ns.adapters) do lines[#lines + 1] = a.label .. ": " .. ns.Status(a) end
    return lines
end

local function ChooseMode(mode)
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
    f:SetSize(360, 330)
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
        ns.Mode, ChooseMode)

    Label("Chat logging", -88)
    local logDD = Dropdown(f, "AltScopeLogDropDown", 0, -104, function()
            local list = { "off", "basic" }
            if ns.IsDevBuild() or ns.ChatLevel() == "verbose" then list[3] = "verbose" end
            return list
        end, function(v) return v:sub(1, 1):upper() .. v:sub(2) end, nil,
        ns.ChatLevel, function(v) ns.SetChatLevel(v) end)

    local status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetPoint("TOPLEFT", 16, -144)
    status:SetWidth(328)
    status:SetJustifyH("LEFT")
    status:SetSpacing(3)

    function ns.RefreshOptions()
        if modeDD then UIDropDownMenu_SetText(modeDD, ns.MODE_TEXT[ns.Mode()]) end
        if logDD then UIDropDownMenu_SetText(logDD, ns.ChatLevel():sub(1, 1):upper() .. ns.ChatLevel():sub(2)) end
        status:SetText(table.concat(StatusLines(), "\n") .. "\n\nA mode change takes effect after /reload.")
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
    "/altscope mode none||ruleset||faction - which alts count (or use the settings window)",
    "/altscope status - mode and each adapted addon",
    "/altscope settings - open the settings window (also: options)",
    "/altscope log off||basic||verbose - chat logging",
    "/altscope test - run the self-tests",
}

SLASH_ALTSCOPE1 = "/altscope"
SLASH_ALTSCOPE2 = "/ascope"
SlashCmdList.ALTSCOPE = function(msg)
    local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(%S*)")
    if cmd == "mode" then
        if not ChooseMode(arg) then ns.Print("Modes: none, ruleset, faction") end
    elseif cmd == "none" or cmd == "ruleset" or cmd == "faction" then
        ChooseMode(cmd)
    elseif cmd == "status" then
        for _, l in ipairs(StatusLines()) do ns.Print(l) end
    elseif cmd == "settings" or cmd == "options" or cmd == "config" then
        ns.OpenOptions()
    elseif cmd == "log" then
        if ns.SetChatLevel(arg) then ns.Print("Chat logging: " .. arg)
        else ns.Print("Chat logging is " .. ns.ChatLevel() .. ". Choose off, basic or verbose.") end
    elseif cmd == "test" then
        if ns.RunTests then ns.RunTests() end
    else
        for _, l in ipairs(StatusLines()) do ns.Print(l) end
        for _, l in ipairs(HELP) do ns.Print(l) end
    end
end
