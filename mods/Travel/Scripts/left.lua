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

-- Counts what is worth finding per crystal, and what is for later, of the types that are on.
-- finds: a SecretSense finds object, after update().
function M.count(finds, of, on)
    local n = { now = {}, later = {} }
    for _, f in ipairs(finds.left) do
        local when = finds:worth(f, on)
        if when then n[when][of[f]] = (n[when][of[f]] or 0) + 1 end
    end
    return n
end

function M.words(n, name)
    if n.now[name] then return n.now[name] .. " left" end
    return n.later[name] and "done for now" or "done"
end

return M
