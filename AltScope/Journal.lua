-- Test journal: a short log in AltScopeDB.journal of what happened in game, each entry tagged with the
-- build version and the TESTING.md step id it proves. tools/release-check.js reads it after the game
-- exits, so those steps get ticked without anyone's word. Counts, modes and rulesets only: never
-- character, realm or guild names. Capped, so it's harmless in a release.
local ADDON_NAME, ns = ...

local JOURNAL_MAX = 100
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local VERSION = (GetMeta and GetMeta(ADDON_NAME, "Version")) or "?"

-- One entry per step and result for this build (the latest, with a count).
function ns.Journal(step, ok, info)
    if not AltScopeDB or ns.demo then return end -- the demo writes nothing (Demo.lua journals after it ends)
    AltScopeDB.journal = AltScopeDB.journal or {}
    local j = AltScopeDB.journal
    ok = ok and true or false
    local n = 0
    for i = #j, 1, -1 do
        local e = j[i]
        if e.step == step and e.v == VERSION and e.ok == ok then n = e.n or 1; table.remove(j, i) break end
    end
    j[#j + 1] = { t = time(), v = VERSION, step = step, ok = ok, info = info, n = n + 1 }
    while #j > JOURNAL_MAX do table.remove(j, 1) end
end

-- For events that can fire on every tooltip: write them once per session.
local once = {}
function ns.JournalOnce(step, ok, info)
    if once[step] or ns.demo then return end
    once[step] = true
    ns.Journal(step, ok, info)
end

-- At login, after the adapters have hooked and applied: the self-tests, the hooks, and the mode and
-- ruleset this login ran with.
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    C_Timer.After(5, function()
        if ns.RunTests then
            local pass, fail = ns.RunTests(true)
            ns.Journal("smoke-selftest", fail == 0, pass .. "/" .. (pass + fail))
        end
        local ok, total, bad = 0, 0, 0
        for _, a in ipairs(ns.adapters or {}) do
            local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded)(a.addon)
            if loaded and (a.hook or a.apply) then
                total = total + 1
                if a.problem or (a.hook and not a.hooked) then bad = bad + 1 else ok = ok + 1 end
            end
        end
        ns.Journal("smoke-hooks", bad == 0 and total > 0, ok .. "/" .. total)
        ns.Journal("acc-mode-" .. ns.Mode(), true, tostring(ns.me.ruleset))
        if ns.me.ruleset then ns.Journal("acc-login-" .. ns.me.ruleset:lower(), true, ns.Mode()) end
    end)
end)
