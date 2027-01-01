-- Run from the repo root: lua tests/clues_test.lua
package.path = "mods/SecretSense/Scripts/?.lua;" .. package.path
local Clues, Finds, data, cfg, texts = require("clues"), require("finds"), require("data"), require("config"), require("clue_texts")
local function eq(a, b, what) if a ~= b then error(("%s: got %s, wanted %s"):format(what, tostring(a), tostring(b)), 2) end end

-- one key shows and hides, the other steps and comes round to the first; every find keeps its own place
local a, b = { k = "relic", g = { "a" } }, { k = "door", g = { "b2", "b" } }
local c = Clues.new({ a = { "one", "two", "three" }, b = { "uno", "dos" } })
local function says(f) local text, n, count = c:say(f, 20, 0); return text and ("%s %d/%d"):format(text, n, count) or "nil" end
eq(says(a), "nil", "off at first")
c:more(a); eq(says(a), "nil", "stepping does not show them"); c:toggle(); eq(says(a), "one 1/3", "and did not skip the gentlest")
c:more(a); eq(says(a), "two 2/3", "a stronger one")
eq(says(b), "uno 1/2", "another find starts gently, also when the last one was at two")
c:more(b); eq(says(b), "dos 2/2", "the last one"); eq(says(a), "two 2/3", "the first find kept its place")
c:toggle(); eq(says(a), "nil", "away at any step"); eq(says(b), "nil", "for every find")
c:toggle(); eq(says(a), "two 2/3", "back where it was")
c:more(a); eq(says(a), "three 3/3", "the strongest"); c:more(a); eq(says(a), "one 1/3", "then round to the first again")

-- what was left in a chest has the clues of the chest
eq((Clues.new({ box = { "in here" } }):lines({ k = "gear", g = { "x" }, i = { "box" } }, 5, 0))[1], "in here", "contents")

-- nobody wrote a clue: distance and height, then the kind when that helps
local function plain(f, metres, up) f.g = { "none" }; return table.concat(c:lines(f, metres, up), "|") end
eq(plain({ k = "relic" }, 43, 1), "About 40 m away.", "level")
eq(plain({ k = "relic" }, 43, -18), "About 40 m away, 20 m below you.", "below")
eq(plain({ k = "relic" }, 6, 5), "Very close, a little above you.", "close")
eq(plain({ k = "relic", w = "home" }, 96, 0), "About 100 m away.|It is alive, and runs when it sees you.", "a creature")
local lone = { k = "relic", g = { "none" } }
eq(says(lone), "About 20 m away. 1/1", "only one thing to say"); c:more(lone); eq(says(lone), "About 20 m away. 1/1", "so stepping changes nothing")
c:more(nil) -- nothing to step through: no error
c:toggle()

-- nothing here any more
eq(c:elsewhere("B", 3), nil, "also off")
c:toggle(); eq(c:elsewhere("B", 3), "Nothing more here for now. B still has 3 worth finding.", "another area")
eq(c:elsewhere(nil), "Nothing left in the places you have been. Time to go somewhere new.", "no other area")
c:toggle(); eq(c:elsewhere("B", 3), nil, "the key puts that away too")

-- what the clue is about when the compass points at nothing
local world = { sections = { A = { name = "A" }, B = { name = "B" }, C = { name = "C" } }, finds = {
    { k = "door", m = "A", x = 30000, y = 0, z = 0, g = { "oneway" }, u = "door" },
    { k = "relic", m = "A", x = 50000, y = 0, z = 0, g = { "far" } },
    { k = "relic", m = "A", x = 100, y = 0, z = 0, g = { "later" }, l = true },
    { k = "coin", m = "A", x = 100, y = 0, z = 0, g = { "off" } },
    { k = "relic", m = "B", x = 90000, y = 0, z = 0, g = { "b1" } }, { k = "relic", m = "B", x = 90000, y = 0, z = 0, g = { "b2" } },
    { k = "relic", m = "B", x = 90000, y = 0, z = 0, g = { "b3" } }, { k = "relic", m = "C", x = 60000, y = 0, z = 0, g = { "c1" } },
} }
local f, at = Finds.new(world, cfg.types), { X = 0, Y = 0, Z = 0 }
local function ahead(got)
    local set = {}; for _, g in ipairs(got) do set[g] = true end
    f:update(set); local find, other, count = f:ahead(at, "A", cfg.compass)
    return (find and find.g[1] or "-") .. "/" .. tostring(other) .. "/" .. tostring(count)
end
eq(ahead({ "b1" }), "oneway/nil/nil", "a door the compass leaves out, beyond its reach")
eq(ahead({ "b1", "oneway" }), "far/nil/nil", "then the next; not one for later or of a type that is off")
eq(ahead({ "b1", "oneway", "far" }), "-/B/2", "another area with what is left there; the nearer C was never visited, so it is not named")
eq(ahead({ "b1", "b2", "b3", "oneway", "far" }), "-/nil/nil", "nothing left anywhere the player has been")

-- the written clues
local known = {}
for _, find in ipairs(data.finds) do for _, g in ipairs(find.g) do known[g] = find end end
for id, lines in pairs(texts) do
    assert(known[id], id .. " is not in data.lua")
    assert(#lines >= 1 and #lines <= 3, id .. ": one to three clues")
    for i, s in ipairs(lines) do
        assert(#s > 0 and #s <= 190, id .. " clue " .. i .. " is too long: " .. #s)
        assert(not s:find("[^\x20-\x7e]"), id .. " clue " .. i .. ": plain characters only")
        assert(s ~= lines[i - 1], id .. " clue " .. i .. " repeats the one before")
    end
end
print("ok")
