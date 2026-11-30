-- More ways to open the settings window (wow-mod-dev ui.md section 4), besides /altscope settings:
-- an Esc > Options > AddOns page and an entry in the addon compartment (the addon list by the
-- minimap). Each is skipped on a client that doesn't have it.
local _, ns = ...
local ICON = "Interface\\AddOns\\AltScope\\Media\\Icon"

-- Esc > Options > AddOns > AltScope: a short page with a button that opens the settings window.
local function AddOptionsPage()
    local panel = CreateFrame("Frame")
    panel.name = "AltScope"
    local logo = panel:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(ICON)
    logo:SetSize(32, 32)
    logo:SetPoint("TOPLEFT", 16, -16)
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("LEFT", logo, "RIGHT", 8, 0)
    title:SetText("AltScope")
    local note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    note:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -10)
    note:SetWidth(560)
    note:SetJustifyH("LEFT")
    note:SetText("Makes your alt addons count only the characters you can trade with. "
        .. "The mode, chat logging and the supported addons are in AltScope's own window.")
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetSize(220, 24)
    open:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -12)
    open:SetText("Open AltScope settings")
    open:SetScript("OnClick", function()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
        if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then HideUIPanel(InterfaceOptionsFrame) end
        ns.OpenOptions()
        ns.JournalOnce("acc-open-optionspage", true)
    end)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        ns.optionsCategory = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(ns.optionsCategory)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
        ns.optionsCategory = panel
    end
end

-- The addon compartment: clicking AltScope there opens the settings window.
local function AddCompartmentEntry()
    local frame = _G.AddonCompartmentFrame
    if not (frame and frame.RegisterAddon) then return end
    frame:RegisterAddon({
        text = "AltScope",
        icon = ICON,
        notCheckable = true,
        func = function()
            ns.OpenOptions()
            ns.JournalOnce("acc-open-compartment", true)
        end,
    })
    ns.compartmentEntry = true
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    local ok, err = pcall(AddOptionsPage)
    if not ok then ns.Print("|cffff5555Couldn't add the Esc > Options page:|r " .. tostring(err)) end
    ok, err = pcall(AddCompartmentEntry)
    if not ok then ns.Print("|cffff5555Couldn't add the addon compartment entry:|r " .. tostring(err)) end
end)
