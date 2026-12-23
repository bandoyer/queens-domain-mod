-- Run from the repo root: lua tests/finds_test.lua
package.path = "mods/SecretSense/Scripts/?.lua;" .. package.path
local Finds, data, cfg = require("finds"), require("data"), require("config")
local function eq(a, b, what) if a ~= b then error(("%s: got %s, wanted %s"):format(what, tostring(a), tostring(b)), 2) end end

local world = { sections = { A = { name = "A" }, B = { name = "B" } }, finds = {
    { k = "chest", m = "A", x = 0, y = 0, z = 0, g = { "c1" } },
    { k = "supply", m = "A", x = 0, y = 0, z = 0, g = { "s1" }, i = { "c1" } },
    { k = "door", m = "A", x = 1000, y = 0, z = 900, g = { "d1" }, s = { { "x" }, { "y" } }, n = 2 },
    { k = "coin", m = "A", x = 3000, y = 0, z = 0, g = { "l1" }, l = true },
    { k = "coin", m = "B", x = 90000, y = 0, z = 0, g = { "b1" } },
} }
local types = cfg.types
local f = Finds.new(world, types)
local at = { X = 0, Y = 0, Z = 0 }

f:update({})
eq(f.count.A.left, 2, "closed chest hides its contents"); eq(f.count.A.later, 1, "tagged later")
local rows, later = f:around(at, cfg)
eq(#rows, 2, "types around"); eq(rows[1].kind, "chest", "nearest first"); eq(rows[1].range, "close", "range")
eq(rows[2].range, "near", "door range"); eq(rows[2].level, "above", "door height"); eq(later, 1, "later around")

eq(#f:around({ X = 0, Y = 0, Z = 2000 }, cfg), 1, "other floors left out")

f:update({ c1 = true })
eq(f.count.A.left, 2, "contents count once the chest is open"); eq(f.count.A.kinds.supply, 1, "leftover")
f:update({ c1 = true, s1 = true, x = true }); eq(f.count.A.left, 1, "one switch is not enough")
f:update({ c1 = true, s1 = true, x = true, y = true }); eq(f.count.A.left, 0, "both switches open the door")
eq(#f:around(at, cfg), 0, "nothing around"); eq(f.count.B.left, 1, "other section untouched")

eq(f:section(at, "B"), "B", "floor decides"); eq(f:section(at, "terrain"), "A", "nearest decides outdoors")
local only = Finds.new(world, { chest = true }); only:update({}); eq(only.count.A.left, 1, "ignored types")

-- the compass
local cw = { sections = { A = { name = "A" }, B = { name = "B" } }, finds = {
    { k = "chest", m = "A", x = 500, y = 0, z = 0, g = { "plain" } }, { k = "supply", m = "A", x = 500, y = 0, z = 0, g = { "p1" }, i = { "plain" } },
    { k = "chest", m = "A", x = 0, y = 2000, z = 0, g = { "good" } }, { k = "gear", m = "A", x = 0, y = 2000, z = 0, g = { "g1" }, i = { "good" } },
    { k = "chest", m = "A", x = 0, y = -9000, z = 0, g = { "unknown" } },
    { k = "supply", m = "A", x = 0, y = -3000, z = 0, g = { "orb" }, o = true },
    { k = "door", m = "A", x = 100, y = 0, z = 0, g = { "later" }, l = true },
    { k = "door", m = "B", x = 100, y = 0, z = 0, g = { "other" } },
    { k = "key", m = "A", x = 20000, y = 0, z = 0, g = { "far" } },
} }
local cf = Finds.new(cw, types); cf:update({})
local on, skipped = cfg.compass, {}
local function aim(current) return cf:target(at, "A", on, cfg.reach_m, skipped, current) end
local t, row = aim(); eq(t.g[1], "good", "nearest chest worth it, not consumables, later or other areas"); eq(row, "chest", "row")
skipped[t] = true; local t2, _, passed = aim(); eq(t2.g[1], "unknown", "skip goes to the next; unknown contents count"); eq(passed, true, "something skipped")
skipped[t2] = true; eq(aim(), nil, "out of reach is out"); skipped = {}
on = { orb = true }; t, row = aim(); eq(t.g[1], "orb", "XP orbs have their own switch"); eq(row, "orb", "orb row")
on = { supply = true }; eq(aim(), nil, "orbs are not consumables, and closed chests need the chest switch")
on = { supply = true, chest = true }; eq(aim().g[1], "plain", "consumables on: their chest counts too")
on = { chest = true, gear = true }; t = aim()
eq(cf:target({ X = 0, Y = -3700, Z = 0 }, "A", on, 100, {}, t), t, "keeps the current find until another is clearly nearer")
eq(cf:target({ X = 0, Y = -5000, Z = 0 }, "A", on, 100, {}, t).g[1], "unknown", "then switches")
eq(Finds.bearing({ x = 100, y = 0 }, at, 0), 0, "ahead"); eq(Finds.bearing({ x = 0, y = 100 }, at, 0), 90, "right")
eq(Finds.bearing({ x = 100, y = 0 }, at, 90), -90, "left after turning right"); eq(math.abs(Finds.bearing({ x = -100, y = 0 }, at, 360)), 180, "behind")

local Choices = require("choices"); local file = os.tmpname(); os.remove(file)
eq(Choices.load(file, cfg.compass).coin, false, "defaults without a file")
local mine = Choices.load(file, cfg.compass); mine.coin, mine.door = true, false; assert(Choices.save(file, mine))
local again = Choices.load(file, cfg.compass); eq(again.coin, true, "kept on"); eq(again.door, false, "kept off"); eq(again.key, true, "kept"); os.remove(file)
assert(cfg.compass.coin == false, "defaults untouched")

-- the real data: finding everything clears everything, finding nothing counts each container once
local real = Finds.new(data, types); local all, ids = {}, 0
for _, d in ipairs(data.finds) do for _, g in ipairs(d.g) do all[g] = true; ids = ids + 1 end end
for _, d in ipairs(data.finds) do
    for _, s in ipairs(d.s or {}) do for _, g in ipairs(s) do all[g] = true end end
    assert(types[d.k] ~= nil, "unknown type " .. d.k); assert(data.sections[d.m], "unknown section " .. d.m)
end
real:update(all)
for m, c in pairs(real.count) do eq(c.left + c.later, 0, "all found in " .. m) end
print("ok, " .. #data.finds .. " finds, " .. ids .. " save IDs")
