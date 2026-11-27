-- Self-tests (/altscope test). They never change settings or saved data.
local _, ns = ...

function ns.RunTests()
    local pass, fail = 0, 0
    local function check(name, got, want)
        if got == want then pass = pass + 1
        else fail = fail + 1; ns.Print("|cffff5555FAIL|r " .. name .. ": got " .. tostring(got) .. ", want " .. tostring(want)) end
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

    check("client: debugstack", type(debugstack), "function")
    check("client: C_GameRules", type(C_GameRules), "table")
    check("client: game ruleset", ns.GameRuleset() ~= nil, true)

    ns.Print(string.format("Self-tests: %d passed, %d failed", pass, fail))
    return fail == 0
end
