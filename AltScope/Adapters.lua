-- Adapters: one per addon. Each replaces a public function of that addon (never a Blizzard
-- function, and never a file of theirs) and/or sets that addon's own options to match the mode.
-- Nothing is copied into their folders, so their updates don't undo this. If an update renames a
-- function, the hook reports it at login instead of failing quietly.
local _, ns = ...
-- LagLensReports.lua is new in 1.1.1: after an in-game update a /reload doesn't load it (the client
-- keeps the .toc it read at startup), so these do nothing until the next restart.
ns.LagCount = ns.LagCount or function() end
ns.LagMark = ns.LagMark or function() end

local IsLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded

-- The file that called the function we replaced (level 1 is this helper, 2 our wrapper).
local function CallerIs(...)
    ns.LagCount("stack-check") -- the costly part of every filtered call, for LagLens
    local s = debugstack and debugstack(3, 1, 0) or ""
    for i = 1, select("#", ...) do
        if s:find((select(i, ...)), 1, true) then return true end
    end
    return false
end

local A = {}
ns.adapters = A

-- Altoholic (through DataStore): its tooltips' "merged realms only" option asks DataStore which
-- realms are connected. Make that mean "same ruleset" and switch Altoholic to it.
A[#A + 1] = {
    key = "altoholic", label = "Altoholic", addon = "DataStore", display = "Altoholic",
    hook = function()
        local DS = _G.DataStore
        if not (DS and DS.GetRealmsConnectedWith and DS.GetRealms and DS.GetAccounts) then
            return false, "DataStore:GetRealmsConnectedWith not found"
        end
        DS.GetRealmsConnectedWith = function(self, realm)
            ns.LagCount("realm-list")
            local out, seen, left = {}, {}, 0
            for account in pairs(self:GetAccounts()) do
                for r in pairs(self:GetRealms(account)) do
                    if r ~= realm and not seen[r] then
                        seen[r] = true
                        if ns.SameRuleset(r, realm) then out[#out + 1] = r else left = left + 1 end
                    end
                end
            end
            if left > 0 then ns.JournalOnce("acc-altoholic-filter", true, left .. " realms left out") end
            return out
        end
        -- On Forever, DataStore reads the realm name while the game is still loading and can get a
        -- blank one, so characters of every ruleset and faction end up under realm "". When that
        -- blank realm is "this realm", Altoholic's tooltip counts all of them. So for the tooltip
        -- only (Altoholic's other screens keep listing everyone), leave out characters not in scope.
        if not DS.GetCharacters then return false, "DataStore:GetCharacters not found" end
        local origChars = DS.GetCharacters
        DS.GetCharacters = function(self, realm, account)
            local out = origChars(self, realm, account)
            if ns.Mode() == "none" or type(out) ~= "table" then return out end
            ns.LagCount("stack-check")
            local s = debugstack and debugstack(2, 1, 0) or ""
            if not (s:find("Altoholic", 1, true) and s:find("Tooltip", 1, true)) then return out end
            ns.LagCount("altoholic-filter")
            local kept, left = {}, 0
            for name, key in pairs(out) do
                local faction = (self.GetCharacterFaction and self:GetCharacterFaction(key)) or ns.CharFaction(name)
                if name == ns.me.name or ns.InScope(ns.CharRuleset(name), faction) then kept[name] = key
                else left = left + 1 end
            end
            if left > 0 then ns.JournalOnce("acc-altoholic-chars", true, left .. " characters left out") end
            return kept
        end
        return true
    end,
    apply = function(mode)
        local o = _G.Altoholic_Tooltip_Options
        if type(o) ~= "table" then return end
        o.ShowAllRealmsCount = false
        o.ShowMergedRealmsCount = true
        o.ShowCrossFactionCount = mode ~= "faction"
    end,
}

-- Titan Gold: "Merge servers" uses Titan's merged-realm list; make it the same-ruleset realms.
-- Titan Gold reads that list once when it loads, so a mode change needs a /reload.
local function TitanRealms()
    local myRealm = GetRealmName() or ""
    local mine = ns.me.ruleset or ns.GameRuleset() or ns.ParseRuleset(myRealm)
    local out, seen = {}, {}
    local function add(realm)
        local n = ns.NormRealm(realm)
        if n ~= "" and not seen[n] then seen[n] = true; out[#out + 1] = n end
    end
    add(myRealm)
    for key in pairs((_G.TitanSettings and TitanSettings.Players) or {}) do
        local realm = key:match("@(.*)$")
        if realm and (ns.Mode() == "none" or (mine and ns.RealmRuleset(realm) == mine)) then add(realm) end
    end
    ns.JournalOnce("acc-titangold-realms", true, #out .. " realms")
    return out
end
A[#A + 1] = {
    key = "titangold", label = "Titan Gold", addon = "TitanGold", perChar = true,
    hook = function()
        local u = _G.Titan_G and Titan_G.utils
        if not (u and u.GetMergedRealms) then return false, "Titan_G.utils.GetMergedRealms not found" end
        u.GetMergedRealms = TitanRealms
        return true
    end,
    apply = function(mode)
        local p = _G.Titan_G and Titan_G.plugins
        if not (p and p.SetVar and _G.TitanPluginSettings and TitanPluginSettings.Gold) then return false end
        p.SetVar("Gold", "AllServers", mode == "none")
        p.SetVar("Gold", "MergeServers", mode ~= "none")
        p.SetVar("Gold", "SeparateServers", false)
        p.SetVar("Gold", "IgnoreFaction", mode ~= "faction")
    end,
}

-- Titan Alts: no filter of its own; filter Titan's character list, only for Titan Alts' calls
-- (Titan's own profile screens keep seeing every character).
A[#A + 1] = {
    key = "titanalts", label = "Titan Alts", addon = "TitanAlts",
    hook = function()
        local u = _G.Titan_G and Titan_G.utils
        if not (u and u.PlayerIter) then return false, "Titan_G.utils.PlayerIter not found" end
        local orig = u.PlayerIter
        u.PlayerIter = function(...)
            local it = orig(...)
            if ns.Mode() == "none" or not CallerIs("TitanAlts") then return it end
            ns.LagCount("titanalts-filter")
            return function()
                while true do
                    local k, v = it()
                    if k == nil then return nil end
                    local name, realm = tostring(k):match("^(.+)@(.*)$")
                    local info = type(v) == "table" and v.Info or {}
                    if not name or name == ns.me.name
                        or ns.InScope(ns.RealmRuleset(realm) or ns.CharRuleset(name), info.faction) then
                        return k, v
                    end
                    ns.JournalOnce("acc-titanalts-filter", true)
                end
            end
        end
        return true
    end,
}

-- Syndicator and Baganator already group Forever characters by ruleset; only their options change.
A[#A + 1] = {
    key = "syndicator", label = "Syndicator / Baganator", addon = "Syndicator",
    apply = function(mode)
        local c = _G.SYNDICATOR_CONFIG
        if type(c) ~= "table" then return false end
        c.tooltips_connected_realms_only_2 = mode ~= "none"
        c.tooltips_faction_only = mode == "faction"
    end,
}

-- Bagnon / Bagnonium (BagBrother): on Forever it saves no realm at all, so use the ruleset
-- AltScope remembers per character. Only tooltips and the gold list are filtered; the bag
-- window's character picker still lists everyone.
local function BagOwnerInScope(o)
    local BB = _G.BagBrother
    if o == BB.player or o == BB.guild then return true end
    if o.isguild then return false end
    local faction = (o.faction == true and "Alliance") or ns.CharFaction(o.name)
    return ns.InScope(ns.CharRuleset(o.name), faction)
end
A[#A + 1] = {
    key = "bagbrother", label = "Bagnon / Bagnonium", addon = "BagBrother",
    hook = function()
        local O = _G.BagBrother and BagBrother.Owners
        if not (O and O.Iterate) then return false, "BagBrother.Owners:Iterate not found" end
        local orig = O.Iterate
        O.Iterate = function(self)
            if ns.Mode() == "none" or not CallerIs("itemTooltips", "currencyTooltips", "playerMoney") then
                return orig(self)
            end
            ns.LagCount("bagnon-filter")
            local list, left = {}, 0
            for _, o in orig(self) do
                if BagOwnerInScope(o) then list[#list + 1] = o else left = left + 1 end
            end
            if left > 0 then ns.JournalOnce("acc-bagbrother-filter", true, left .. " left out") end
            return ipairs(list)
        end
        return true
    end,
}

-- ArkInventory's "Switch Character" menu lists the characters saved on your realm, and on Forever
-- it saved a blank realm for most of them, so every ruleset and faction lands in one list. List
-- them all, grouped by ruleset and faction: yours open at the top, each other group folded into
-- one line that opens its characters on hover. Its own submenus (erase, accounts) stay its own.
local GROUP_PREFIX = "ALTSCOPE_GROUP_"
local function ArkRank(g) return ns.GroupRank(g.rs, g.faction, ns.me) end
local function ArkGroups(AI, loc_id, me)
    local byKey, groups, otherAccounts = {}, {}, false
    for _, tp in AI.spairs(AI.db.player.data, function(a, b) return a < b end) do
        local i = tp.info
        if i.account_id ~= me.account_id then
            local acct = AI.db.account.data[i.account_id]
            if acct and acct.used == "Y" then otherAccounts = true end
        elseif tp.location[loc_id] and tp.location[loc_id].slot_count ~= 0 then
            local rs = ns.CharRuleset(((i.name or ""):gsub("%-", " "))) or ns.RealmRuleset(i.realm) or "?"
            local key = rs .. ":" .. tostring(i.faction)
            local g = byKey[key]
            if not g then
                g = { key = key, rs = rs, faction = i.faction, list = {},
                    label = (rs == "?" and "Unknown ruleset" or rs) .. " - " .. (i.faction_local or i.faction or "?") }
                byKey[key] = g
                groups[#groups + 1] = g
            end
            g.list[#g.list + 1] = i
        end
    end
    table.sort(groups, function(a, b)
        if ArkRank(a) ~= ArkRank(b) then return ArkRank(a) < ArkRank(b) end
        return a.label < b.label
    end)
    return groups, byKey, otherAccounts
end
local function ArkCharLines(AI, D, loc_id, me, g)
    for _, i in ipairs(g.list) do
        D:AddLine("text", AI.DisplayName4(i, me.faction), "isRadio", true,
            "checked", me.player_id == i.player_id, "closeWhenClicked", true,
            "func", function() AI.Frame_Main_Show(loc_id, i.player_id) end,
            "hasArrow", true, "value", string.format("SWITCH_CHARACTER_ERASE_%s", i.player_id))
    end
end
local function ArkSwitchMenu(orig)
    return function(offset, level, value, frame)
        local AI = _G.ArkInventory
        local ok, loc_id = pcall(function() return frame:GetParent():GetParent().ARK_Data.loc_id end)
        local where = ok and AI.Global.Location[loc_id]
        local groupKey = type(value) == "string" and value:match("^" .. GROUP_PREFIX .. "(.+)$")
        if ns.Mode() == "none" or not where or where.isAccount or loc_id == AI.Const.Location.Vault
            or (level ~= 1 + offset and not groupKey) then
            return orig(offset, level, value, frame)
        end
        local me = AI.Codex.GetLocation(loc_id).player.data.info
        local groups, byKey, otherAccounts = ArkGroups(AI, loc_id, me)
        local D = AI.Lib.Dewdrop
        if groupKey then -- a folded group, opened
            if byKey[groupKey] then ArkCharLines(AI, D, loc_id, me, byKey[groupKey]) end
            return
        end
        local button = AI.Const.ButtonData[AI.ENUM.BUTTONID.SwitchCharacter]
        D:AddLine("icon", button.Texture, "text", button.Name, "isTitle", true)
        local folded = false
        for _, g in ipairs(groups) do
            if ArkRank(g) == 1 then
                D:AddLine()
                D:AddLine("text", g.label, "isTitle", true)
                ArkCharLines(AI, D, loc_id, me, g)
            else
                if not folded then D:AddLine(); folded = true end
                D:AddLine("text", g.label .. " (" .. #g.list .. ")", "hasArrow", true, "value", GROUP_PREFIX .. g.key)
            end
        end
        if otherAccounts then
            D:AddLine()
            D:AddLine("text", AI.Localise["ACCOUNT"], "hasArrow", true, "value", "SWITCH_ACCOUNT")
        end
        ns.JournalOnce("acc-ark-switch", true, #groups .. " groups")
    end
end

-- ArkInventory: its "connected realms" check becomes "same ruleset"; its own realm and faction
-- options do the rest.
A[#A + 1] = {
    key = "arkinventory", label = "ArkInventory", addon = "ArkInventory",
    hook = function()
        local AI = _G.ArkInventory
        if not (AI and AI.IsConnectedRealm) then return false, "ArkInventory.IsConnectedRealm not found" end
        local orig = AI.IsConnectedRealm
        AI.IsConnectedRealm = function(a, b)
            if ns.Mode() == "none" then return orig(a, b) end
            local same = ns.SameRuleset(a, b)
            if not same and orig(a, b) then ns.JournalOnce("acc-ark-filter", true) end
            return same
        end
        if not AI.MenuSwitchCharacter then return false, "ArkInventory.MenuSwitchCharacter not found" end
        AI.MenuSwitchCharacter = ArkSwitchMenu(AI.MenuSwitchCharacter)
        return true
    end,
    apply = function(mode)
        local t = _G.ArkInventory and ArkInventory.db and ArkInventory.db.option
            and ArkInventory.db.option.tooltip
        if not t then return false end
        for _, k in ipairs({ "itemcount", "money" }) do
            if type(t[k]) == "table" then
                t[k].realm = mode ~= "none"
                t[k].crossrealm = true
                t[k].faction = mode == "faction"
            end
        end
    end,
}

-- ForeverPlus: its info bar's gold list has its own scope ("all", "ruleset", "faction") and an
-- option to leave the characters not counted out of the list rather than graying them out.
A[#A + 1] = {
    key = "foreverplus", label = "ForeverPlus gold", addon = "ForeverPlus",
    apply = function(mode)
        local FP = _G.ForeverPlus
        local db = FP and FP.modules and FP.modules.InfoBar and FP.modules.InfoBar.db
        if type(db) ~= "table" then return false end
        db.goldScope = mode == "none" and "all" or mode
        db.goldHideOthers = mode ~= "none"
    end,
}

-- Shown in status only.
A[#A + 1] = { key = "tsm", label = "TradeSkillMaster", addon = "TradeSkillMaster",
    note = "already counts only the same ruleset and faction" }
A[#A + 1] = { key = "accountant", label = "Accountant Classic", addon = "Accountant_Classic", unsupported = true,
    note = "not adapted: use its own Server and Faction dropdowns" }

function ns.HookAll()
    for _, a in ipairs(A) do
        if a.hook and not a.hooked and IsLoaded(a.addon) then
            local ok, hooked, why = pcall(a.hook)
            a.hooked = ok and hooked or false
            a.problem = (not ok and tostring(hooked)) or (not hooked and why) or nil
        end
    end
end

-- Apply each addon's options once per mode (per character for per-character settings), so a
-- setting you change in that addon afterwards stays until you pick a mode again.
function ns.ApplyAll(force)
    if ns.DemoBlocks(true) then return end -- picked up at the next login or mode change
    local mode = ns.Mode()
    local mine = ns.me.name and AltScopeDB.chars[ns.me.name]
    if force then ns.LagMark("options set again for every addon") end
    for _, a in ipairs(A) do
        if a.apply and IsLoaded(a.addon) then
            local store = a.perChar and mine or AltScopeDB
            if store then
                store.applied = store.applied or {}
                if force or store.applied[a.key] ~= mode then
                    local ok, res = pcall(a.apply, mode)
                    if ok and res ~= false then
                        store.applied[a.key] = mode
                        ns.Log("verbose", a.label .. ": options set for " .. ns.MODE_TEXT[mode])
                    elseif not ok then
                        a.problem = tostring(res)
                    end
                end
            end
        end
    end
end

function ns.Status(a)
    if not IsLoaded(a.addon) then return "not loaded" end
    if a.problem then return "|cffff5555problem:|r " .. a.problem end
    if a.note then return a.note end
    if a.hook and not a.hooked then return "|cffff5555not hooked|r" end
    return "|cff55ff55ok|r"
end

ns.HookAll() -- the adapted addons are OptionalDeps, so they're loaded already

local hookWarned
function ns.OnLogin()
    ns.HookAll()
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", function(self)
        self:UnregisterAllEvents()
        -- Titan loads its per-character settings around now; give it a moment.
        C_Timer.After(3, function()
            ns.ApplyAll(false)
            if hookWarned then return end
            hookWarned = true
            for _, a in ipairs(A) do
                if a.problem then
                    ns.Print("|cffff5555" .. a.label .. " changed and AltScope can't adapt it:|r "
                        .. a.problem .. ". /altscope status shows the rest.")
                end
            end
        end)
    end)
end
