-- Reports to LagLens (optional; see LagLens's API.md), so a lag snapshot shows what AltScope was
-- doing: how often its filters ran inside other addons' tooltips and lists, and its mode. Every
-- helper does nothing without LagLens. Keys are constant words; no names ever go in.
local _, ns = ...
local LL = _G.LagLens -- loaded first when present (## OptionalDeps)
local ADDON = "AltScope"

-- Work, counted where it happens in Adapters.lua. Hot paths: no strings built here.
function ns.LagCount(key, n) if LL and LL.Count then LL.Count(ADDON, key, n) end end
function ns.LagMark(text) if LL and LL.Mark then LL.Mark(ADDON, text) end end

-- State, read at each snapshot and by /laglens api: values AltScope already keeps, no scans.
if LL and LL.Provide then
    LL.Provide(ADDON, function()
        local hooked, problems = 0, 0
        for _, a in ipairs(ns.adapters or {}) do
            if a.problem then problems = problems + 1 elseif a.hooked then hooked = hooked + 1 end
        end
        return { mode = ns.Mode and ns.Mode() or "?", hooked = hooked, problems = problems,
            demo = ns.demo ~= nil, ruleset = ns.me and ns.me.ruleset or "?" }
    end)
end
