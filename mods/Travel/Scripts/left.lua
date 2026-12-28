-- How much is left to find around each crystal. Every find belongs to the nearest crystal, in its own section if there is one.
-- Plain Lua with no game calls, so tests/travel_test.lua can run it.
local M = {}

local function dist(f, c) return (f.x - c.x) ^ 2 + (f.y - c.y) ^ 2 + (f.z - c.z) ^ 2 end

-- Returns find -> name of its crystal.
function M.assign(finds, crystals)
    local of = {}
    for _, f in ipairs(finds) do
        local best, bestD, bestOwn
        for name, c in pairs(crystals) do
            local d, own = dist(f, c), c.m == f.m
            if not best or (own and not bestOwn) or (own == bestOwn and d < bestD) then best, bestD, bestOwn = name, d, own end
        end
        of[f] = best
    end
    return of
end

-- Counts what is left per crystal. finds: a SecretSense finds object, after update().
function M.count(finds, of)
    local n = {}
    for _, f in ipairs(finds.left) do
        if not finds:later(f) then n[of[f]] = (n[of[f]] or 0) + 1 end
    end
    return n
end

return M
