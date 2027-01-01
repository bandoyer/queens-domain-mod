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
    self.keys = data.keys or { c = {}, g = {} } -- keys that can be taken out again: their names and all slots for them
    self.carried, self.cares = {}, {} -- cares: the items that decide what can be reached
    for _, name in ipairs(self.keys.c) do self.cares[name] = true end
    for _, gate in ipairs(self.gates) do for _, o in ipairs(gate.o or {}) do if o.c then self.cares[o.c] = true end end end
    self.inside = {} -- container save ID -> the finds in it
    for _, f in ipairs(data.finds) do
        for _, g in ipairs(f.i or {}) do
            local t = self.inside[g] or {}
            self.inside[g] = t; t[#t + 1] = f
        end
    end
    return self
end

-- Can this gate be passed? Yes when it was opened already, or when enough of what opens it is at hand: a lever or puzzle
-- that was used, a lever that can be walked up to, a key that is carried or was put in. Keys that can be taken out again
-- fit every slot for such keys, so what counts is how many the player has, and whether the slots can be walked up to.
local function isOpen(self, gate, got, free)
    if any(gate.g, got) then return true end
    for _, r in ipairs(gate.v or {}) do if not free[r] then return false end end
    if gate.loose then return self.loose >= gate.n end
    local ready = 0
    for _, o in ipairs(gate.o or {}) do
        if (o.g and any(o.g, got)) or (o.v and free[o.v]) or (o.c and self.carried[o.c]) then ready = ready + 1 end
    end
    return gate.o ~= nil and ready >= gate.n
end

-- The spaces behind locked gates that can be entered. Space 0 is the open world.
function M:enter(got)
    self.got, self.loose = got, 0
    for _, name in ipairs(self.keys.c) do if self.carried[name] then self.loose = self.loose + 1 end end
    for _, slot in ipairs(self.keys.g) do if got[slot] then self.loose = self.loose + 1 end end
    local free = { [0] = true }
    for r in pairs(self.opened) do free[r] = true end
    for _, f in ipairs(self.all) do
        if f.r and any(f.g, got) then free[f.r] = true end -- something was taken there, so there is a way in
    end
    local more = true
    while more do
        more = false
        for _, gate in ipairs(self.gates) do
            if isOpen(self, gate, got, free) then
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

-- What the player carries now, item name -> how many. A key is gone from it once used up, so it opens one chest at a time.
-- Returns true when this changes which gates can be passed.
function M:carry(items)
    local before, news = self.carried, false
    self.carried = items
    for name in pairs(self.cares) do news = news or (before[name] == nil) ~= (items[name] == nil) end
    if news and self.got then self:enter(self.got) end
    return news
end

-- Is this find too far to dash to yet? f.d is how many dashes in a row it takes: one for each wind gem.
-- Two items make up for missing gems: one to fly with, and one that adds more dashes.
local GEM, WINGS = "FlyingSwordChargeRelic", { "StrangeMushroom", "FlyingSwordChargeRelic_Secret" }
local function tooFar(self, f)
    if not f.d or (self.carried[GEM] or 0) >= f.d then return false end
    for _, name in ipairs(WINGS) do if self.carried[name] then return false end end
    return true
end

-- Something to come back for: the game says so itself, it is out of reach, it is behind a gate that is still locked,
-- or it is a locked chest and the player does not have the key.
function M:later(f) return f.l or tooFar(self, f) or (f.r ~= nil and not self.free[f.r]) or (f.c ~= nil and not self.carried[f.c]) end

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

-- Is a find worth finding when these types are on? "now", "later" or nil.
-- A chest or crate is when something in it is, or when the data does not say what is in it.
-- anyway: also when the find's own type is off.
function M:worth(f, on, anyway)
    if not (anyway or on[row(f)]) then return nil end
    local when = self:later(f) and "later" or "now"
    if f.k ~= "chest" and f.k ~= "crate" then return when end
    local known, inside = false, nil
    for _, g in ipairs(f.g) do
        for _, c in ipairs(self.inside[g] or {}) do
            known = true
            if on[row(c)] then
                if when == "now" and not self:later(c) then return "now" end
                inside = "later"
            end
        end
    end
    if known then return inside end
    return when
end

-- Can the compass point at it? Not at a door that switches somewhere else open.
function M:wanted(f, on) return not f.s and not shut(self, f) and self:worth(f, on) == "now" end

-- What is left in a section: how many now and for later of the types that are on, how many now per compass row
-- (also the rows that are off), and whether the rest is only "small" stuff or has something "big" in it.
local BIG = { door = true, upgrade = true, gear = true, relic = true, chest = true, key = true }
function M:verdict(section, on)
    local v = { now = 0, later = 0, rows = {} }
    for _, f in ipairs(self.left) do
        if f.m == section then
            local r, when = row(f), self:worth(f, on)
            if when then v[when] = v[when] + 1
            elseif self:worth(f, BIG) then v.rest = "big"
            else v.rest = v.rest or "small" end
            if self:worth(f, on, true) == "now" then v.rows[r] = (v.rows[r] or 0) + 1 end
        end
    end
    return v
end

-- The verdict in words: two lines, and whether it is time to move on.
function M.words(v)
    if v.now > 0 then return v.now .. " worth finding", v.later > 0 and "+" .. v.later .. " for later" or "", false end
    if v.later > 0 then return "Done for now", v.later .. " for later", true end
    return "Done here", v.rest == "big" and "the rest is switched off" or v.rest and "only small stuff left" or "everything found", true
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

-- What a clue is about when the compass points at nothing: the nearest find worth finding in this section, however far,
-- also a secret door the compass leaves out. Without one: another section to go to, with how many it has.
-- Only sections where something was found before, so this does not give away new places.
function M:ahead(p, section, on)
    local best, bestD, other, otherD
    for _, f in ipairs(self.left) do
        if self:worth(f, on) == "now" then
            local d = M.distance(f, p)
            if f.m == section then
                if not bestD or d < bestD then best, bestD = f, d end
            elseif self.visited[f.m] and (not otherD or d < otherD) then other, otherD = f.m, d end
        end
    end
    if best then return best end
    return nil, other, other and self:verdict(other, on).now
end

-- got: set of save IDs that are done. Works out what is left once per save change.
function M:update(got)
    self.left, self.visited = {}, {}
    self:enter(got)
    for _, f in ipairs(self.finds) do
        local found = any(f.g, got)
        if found then self.visited[f.m] = true end
        if not found and f.s then -- a door opened by switches saves the switches, not itself
            local used = 0
            for _, switch in ipairs(f.s) do if any(switch, got) then used = used + 1 end end
            found = used >= f.n
        end
        -- things still inside a closed chest or crate are covered by the container
        if not found and (not f.i or any(f.i, got)) then self.left[#self.left + 1] = f end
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

return M
