-- What is left, and what is near. Plain Lua with no game calls, so tests/finds_test.lua can run it.
local M = {}
M.__index = M

local function any(ids, got)
    for _, g in ipairs(ids) do if got[g] then return true end end
    return false
end

function M.new(data, types)
    local self = setmetatable({ sections = data.sections, finds = {} }, M)
    for _, f in ipairs(data.finds) do
        if types[f.k] then self.finds[#self.finds + 1] = f end
    end
    self.all = data.finds
    self.inside = {} -- container save ID -> the finds in it
    for _, f in ipairs(data.finds) do
        for _, g in ipairs(f.i or {}) do
            local t = self.inside[g] or {}
            self.inside[g] = t; t[#t + 1] = f
        end
    end
    return self
end

-- The compass row a find belongs to.
local function row(f) return f.o and "orb" or f.k == "crate" and "chest" or f.k end

-- A chest or crate is worth pointing at when something in it is, or when the data does not say what is in it.
function M:wanted(f, on)
    if f.l or not on[row(f)] then return false end
    if f.k ~= "chest" and f.k ~= "crate" then return true end
    local known = false
    for _, g in ipairs(f.g) do
        for _, c in ipairs(self.inside[g] or {}) do
            known = true
            if not c.l and on[row(c)] then return true end
        end
    end
    return not known
end

-- The find the compass points at: the nearest wanted one in this section that was not skipped.
-- It keeps to the current one until another is clearly nearer, so the marker does not jump back and forth.
function M:target(p, section, on, reach, skipped, current)
    local best, bestD, currentD, passed
    for _, f in ipairs(self.left) do
        if f.m == section and self:wanted(f, on) then
            local d = M.distance(f, p)
            if d > reach then -- too far
            elseif skipped[f] then passed = true
            else
                if f == current then currentD = d end
                if not bestD or d < bestD then best, bestD = f, d end
            end
        end
    end
    if currentD and bestD > currentD * 0.8 then best = current end
    return best, best and row(best), passed
end

-- got: set of save IDs that are done. Works out the state of every find once per save change.
function M:update(got)
    self.left, self.count = {}, {}
    for m in pairs(self.sections) do self.count[m] = { found = 0, left = 0, later = 0, kinds = {} } end
    for _, f in ipairs(self.finds) do
        local c = self.count[f.m]
        local found = any(f.g, got)
        if not found and f.s then -- a door opened by switches saves the switches, not itself
            local used = 0
            for _, switch in ipairs(f.s) do if any(switch, got) then used = used + 1 end end
            found = used >= f.n
        end
        if found then
            if not f.i then c.found = c.found + 1 end
        elseif not f.i or any(f.i, got) then
            -- things still inside a closed chest or crate are covered by the container
            self.left[#self.left + 1] = f
            if f.l then
                c.later = c.later + 1
            else
                c.left = c.left + 1
                c.kinds[f.k] = (c.kinds[f.k] or 0) + 1
            end
        end
    end
end

local function dist(f, p)
    return math.sqrt((f.x - p.X) ^ 2 + (f.y - p.Y) ^ 2 + (f.z - p.Z) ^ 2) / 100
end
M.distance = dist

-- Degrees to turn right to face the find, for someone at p looking along yaw.
function M.bearing(f, p, yaw)
    return (math.deg(math.atan(f.y - p.Y, f.x - p.X)) - yaw + 180) % 360 - 180
end

-- floor: the map the player stands on. Outdoors that is shared terrain, then the nearest find decides.
function M:section(p, floor)
    if floor and self.sections[floor] then return floor end
    local best, bestD
    for _, f in ipairs(self.all) do
        local d = dist(f, p)
        if not bestD or d < bestD then best, bestD = f.m, d end
    end
    return best
end

-- One line per type, nearest first, and how many of the finds in reach are for later.
function M:around(p, cfg)
    local by, rows, later = {}, {}, 0
    for _, f in ipairs(self.left) do
        local d = dist(f, p)
        if d <= cfg.around_m and math.abs(f.z - p.Z) <= cfg.floor_m * 100 then
            if f.l then
                later = later + 1
            else
                local r = by[f.k]
                if not r then r = { kind = f.k, n = 0, d = math.huge }; by[f.k] = r; rows[#rows + 1] = r end
                r.n = r.n + 1
                if d < r.d then r.d, r.dz = d, (f.z - p.Z) / 100 end
            end
        end
    end
    table.sort(rows, function(a, b) return a.d < b.d end)
    for _, r in ipairs(rows) do
        r.range = r.d <= cfg.close_m and "close" or r.d <= cfg.near_m and "near" or "around"
        r.level = r.dz > cfg.level_m and "above" or r.dz < -cfg.level_m and "below" or nil
    end
    return rows, later
end

return M
