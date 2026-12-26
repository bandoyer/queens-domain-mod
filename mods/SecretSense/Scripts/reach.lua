-- Is a find in the same space as the player, or behind a wall?
-- Feels its way from the player to the find in steps of a metre, always trying the most promising step next.
-- Plain Lua: the caller passes clear(a, b, width), which says whether nothing solid is between two points.
-- A step needs room for a body, so it does not slip through a crack in a gate; seeing the find only needs a line.
local M = {}
M.__index = M

local STEP = 100
local BODY = 25 -- radius in cm
local AIM = { 60, 20, 120 } -- looks at a find from a little above its foot, so its own chest is not in the way
local SIDES = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

local function far(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2 + (a.Z - b.Z) ^ 2) end

-- detour_m: how much longer than the straight line the way may be. steps: give up after this many.
function M.new(from, find, detour_m, steps)
    local start = { X = from.X, Y = from.Y, Z = from.Z, i = 0, j = 0, k = 0, way = 0 }
    local goal = { X = find.x, Y = find.y, Z = find.z + AIM[1] }
    start.score = far(start, goal)
    return setmetatable({ find = find, goal = goal, start = start, open = { start }, seen = { ["0 0 0"] = true },
                          longest = start.score + detour_m * 100, steps = steps }, M)
end

local function sees(self, a, clear)
    if far(a, self.goal) > 400 then return false end
    for _, up in ipairs(AIM) do
        if clear(a, { X = self.find.x, Y = self.find.y, Z = self.find.z + up }, 0) then return true end
    end
    return false
end

-- Does some of the work: at most `budget` steps. Returns true (same space), false (behind a wall) or nil (not done yet).
function M:run(budget, clear)
    for _ = 1, budget do
        local best
        for n, a in ipairs(self.open) do if not best or a.score < self.open[best].score then best = n end end
        if not best or self.steps <= 0 then return false end
        self.steps = self.steps - 1
        local a = self.open[best]
        self.open[best] = self.open[#self.open]; self.open[#self.open] = nil
        if sees(self, a, clear) then return true end
        for _, s in ipairs(SIDES) do
            local i, j, k = a.i + s[1], a.j + s[2], a.k + s[3]
            local name = i .. " " .. j .. " " .. k
            if not self.seen[name] then
                local b = { i = i, j = j, k = k, way = a.way + STEP,
                            X = self.start.X + i * STEP, Y = self.start.Y + j * STEP, Z = self.start.Z + k * STEP }
                b.score = b.way + far(b, self.goal)
                if b.score > self.longest then self.seen[name] = true
                elseif clear(a, b, BODY) then self.seen[name] = true; self.open[#self.open + 1] = b end
            end
        end
    end
end

return M
