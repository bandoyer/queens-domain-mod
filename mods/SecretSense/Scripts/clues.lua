-- Clues for a find, from a gentle one to nearly the answer. Plain Lua with no game calls, so tests/clues_test.lua can run it.
-- One key does it all: show the clue, a stronger one, and after the last one put it away.
local C = {}
C.__index = C

-- written: save ID -> clues, the gentlest first
function C.new(written) return setmetatable({ written = written, on = false, step = {} }, C) end

local function find_in(written, ids)
    for _, g in ipairs(ids or {}) do if written[g] then return written[g] end end
end

local function round(n, to) return math.floor(n / to + 0.5) * to end

-- How far and how high, for a find nobody wrote clues for.
local function where(metres, up)
    local far = metres < 10 and "Very close" or ("About %d m away"):format(round(metres, 10))
    if math.abs(up) < 4 then return far .. "." end
    local height = math.abs(up) < 10 and "a little" or ("%d m"):format(round(math.abs(up), 5))
    return ("%s, %s %s you."):format(far, height, up > 0 and "above" or "below")
end

local function what(f)
    if f.s then return "It is a door that only opens with something elsewhere." end
    if f.u then return "It is a false wall that opens from one side only. This may be the wrong side." end
    if f.k == "door" then return "It is a false wall. Look for odd seams, or a skeleton that seems to point at something." end
    if f.w then return "It is alive, and runs when it sees you." end
    if f.k == "crate" then return "It is inside something you can break." end
end

-- All clues for a find, metres away and up metres higher than the player.
-- What was left in an opened chest has the clues of the chest.
function C:lines(f, metres, up)
    return find_in(self.written, f.g) or find_in(self.written, f.i) or { where(metres, up), what(f) }
end

-- The key. f: the find the clue is about, or nil when there is none. Clues start again where they were put away.
function C:press(f)
    if not self.on then self.on = true
    elseif f and (self.step[f] or 1) < #self:lines(f, 0, 0) then self.step[f] = (self.step[f] or 1) + 1
    else self.on = false end
end

-- The clue to show now, and whether there is a stronger one. nil when clues are put away.
function C:say(f, metres, up)
    if not self.on then return nil end
    local lines = self:lines(f, metres, up)
    local n = math.min(self.step[f] or 1, #lines)
    return lines[n], n < #lines
end

-- When nothing is left here. other: the name of another area, with how many are worth finding there, or nil.
function C:elsewhere(other, count)
    if not self.on then return nil end
    if not other then return "Nothing left in the places you have been. Time to go somewhere new." end
    return ("Nothing more here for now. %s still has %d worth finding."):format(other, count)
end

return C
