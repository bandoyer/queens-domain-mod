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
