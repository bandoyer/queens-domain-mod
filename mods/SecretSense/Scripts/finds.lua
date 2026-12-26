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
    self.creatures = {}
    for _, f in ipairs(self.finds) do if f.w then self.creatures[#self.creatures + 1] = f end end
    self.gates, self.opened = data.gates or {}, {} -- opened: spaces the player turned out to be in
    self.inside = {} -- container save ID -> the finds in it
    for _, f in ipairs(data.finds) do
        for _, g in ipairs(f.i or {}) do
            local t = self.inside[g] or {}
            self.inside[g] = t; t[#t + 1] = f
        end
    end
    return self
end

-- The game saves a gate, or the levers and keys that open it.
local function isOpen(gate, got)
    if any(gate.g, got) then return true end
    local used = 0
    for _, switch in ipairs(gate.s or {}) do if any(switch, got) then used = used + 1 end end
    return gate.s ~= nil and used >= gate.n
end

-- The spaces behind locked gates that can be entered. Space 0 is the open world.
function M:enter(got)
    local free = { [0] = true }
    for r in pairs(self.opened) do free[r] = true end
    for _, f in ipairs(self.all) do
        if f.r and any(f.g, got) then free[f.r] = true end -- something was taken there, so there is a way in
    end
    local more = true
    while more do
        more = false
        for _, gate in ipairs(self.gates) do
            if isOpen(gate, got) then
                local touched = false
                for _, r in ipairs(gate.t) do touched = touched or free[r] end
                for _, r in ipairs(gate.t) do
                    if touched and not free[r] then free[r], more = true, true end
                end
            end
        end
    end
    self.free = free
end

-- Something to come back for: the game says so itself, or it is behind a gate that is still locked.
function M:later(f) return f.l or (f.r ~= nil and not self.free[f.r]) end

-- The player can walk up to this find, so its space is open after all. Returns true when that is news.
function M:found_way(f)
    if not f.r or self.free[f.r] then return false end
    self.opened[f.r] = true
    return true
end

-- The nearest find left behind a locked gate, if it is this close.
function M:shut_near(p, metres)
    local best, bestD = nil, metres
    for _, f in ipairs(self.left) do
        if f.r and not self.free[f.r] then
            local d = M.distance(f, p)
            if d <= bestD then best, bestD = f, d end
        end
    end
    return best
end

-- A one-way secret door only counts as near while the player can walk up to the side it opens from (self.door).
-- From anywhere else it is just a wall.
local function shut(self, f) return f.u ~= nil and f ~= self.door end

-- The nearest one-way door left within this distance for which opens(f) holds.
function M:door_near(p, metres, opens)
    local best, bestD = nil, metres
    for _, f in ipairs(self.left) do
        if f.u and not self:later(f) then
            local d = M.distance(f, p)
            if d <= bestD and opens(f) then best, bestD = f, d end
        end
    end
    return best
end

-- The compass row a find belongs to.
local function row(f) return f.o and "orb" or f.k == "crate" and "chest" or f.k end

-- A chest or crate is worth pointing at when something in it is, or when the data does not say what is in it.
function M:wanted(f, on)
    if self:later(f) or not on[row(f)] or shut(self, f) then return false end
    if f.s then return false end -- opened by switches somewhere else, not at the door
    if f.k ~= "chest" and f.k ~= "crate" then return true end
    local known = false
    for _, g in ipairs(f.g) do
        for _, c in ipairs(self.inside[g] or {}) do
            known = true
            if not self:later(c) and on[row(c)] then return true end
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
    self:enter(got)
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
            if self:later(f) then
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

-- A creature walks around: its find goes along. Without a position it is back at its home.
function M.move(f, pos)
    f.home = f.home or { x = f.x, y = f.y, z = f.z }
    if pos then f.x, f.y, f.z = pos.X, pos.Y, pos.Z else f.x, f.y, f.z = f.home.x, f.home.y, f.home.z end
end

-- Degrees to turn right to face the find, for someone at p looking along yaw.
function M.bearing(f, p, yaw)
    return (math.deg(math.atan(f.y - p.Y, f.x - p.X)) - yaw + 180) % 360 - 180
end

-- floor: the map the player stands on. Outdoors that is shared terrain, then the nearest find decides.
function M:section(p, floor)
    if floor and self.sections[floor] then return floor end
    local best, bestD
    for _, f in ipairs(self.all) do
        local d = dist(f.home or f, p)
        if not bestD or d < bestD then best, bestD = f.m, d end
    end
    return best
end

-- One line per type, nearest first, and how many of the finds in reach are for later.
function M:around(p, cfg)
    local by, rows, later = {}, {}, 0
    for _, f in ipairs(self.left) do
        local d = dist(f, p)
        if d <= cfg.around_m and not shut(self, f) and math.abs(f.z - p.Z) <= cfg.floor_m * 100 then
            if self:later(f) then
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
