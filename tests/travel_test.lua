-- Run from the repo root: lua tests/travel_test.lua
package.path = "mods/Travel/Scripts/?.lua;" .. package.path
local left, crystals = require("left"), require("crystals")
local function eq(a, b, what) if a ~= b then error(("%s: got %s, wanted %s"):format(what, tostring(a), tostring(b)), 2) end end
local C = { near = { m = "B", x = 0, y = 0, z = 0 }, far = { m = "A", x = 5000, y = 0, z = 0 }, farther = { m = "A", x = 9000, y = 0, z = 0 } }
local a, b, c = { m = "A", x = 100, y = 0, z = 0 }, { m = "C", x = 100, y = 0, z = 0 }, { m = "A", x = 8000, y = 0, z = 0 }
local of = left.assign({ a, b, c }, C)
eq(of[a], "far", "its own section first"); eq(of[b], "near", "no crystal in its section: the nearest"); eq(of[c], "farther", "nearest in the section")
local on, off = { chest = true }, { m = "A", x = 100, y = 0, z = 0 }; of[off] = "far"
local n = left.count({ left = { a, b, c, off }, worth = function(_, f, types) eq(types, on, "the choices"); return f == c and "later" or f ~= off and "now" or nil end }, of, on)
eq(n.now.far, 1, "a type that is off is not counted"); eq(n.now.near, 1, "counted"); eq(n.now.farther, nil, "for later is kept apart")
eq(left.words(n, "far"), "1 left", "words"); eq(left.words(n, "farther"), "done for now", "words"); eq(left.words(n, "none"), "done", "words")
-- the real data
package.path = "mods/SecretSense/Scripts/?.lua;" .. package.path
local settings = dofile("mods/SecretSense/Scripts/config.lua")
local finds = require("finds").new(require("data"), settings.types)
finds:update({}); local total, all = 0, 0
for name, k in pairs(left.count(finds, left.assign(finds.finds, crystals), settings.compass).now) do assert(crystals[name], name); total = total + k end
for m in pairs(finds.sections) do all = all + finds:verdict(m, settings.compass).now end -- the same as the verdicts together
eq(total, all, "every find belongs to one crystal"); print("ok, " .. total .. " finds around the crystals")
