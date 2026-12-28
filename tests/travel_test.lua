-- Run from the repo root: lua tests/travel_test.lua
package.path = "mods/Travel/Scripts/?.lua;" .. package.path
local left, crystals = require("left"), require("crystals")
local function eq(a, b, what) if a ~= b then error(("%s: got %s, wanted %s"):format(what, tostring(a), tostring(b)), 2) end end
local C = { near = { m = "B", x = 0, y = 0, z = 0 }, far = { m = "A", x = 5000, y = 0, z = 0 }, farther = { m = "A", x = 9000, y = 0, z = 0 } }
local a, b, c = { m = "A", x = 100, y = 0, z = 0 }, { m = "C", x = 100, y = 0, z = 0 }, { m = "A", x = 8000, y = 0, z = 0 }
local of = left.assign({ a, b, c }, C)
eq(of[a], "far", "its own section first"); eq(of[b], "near", "no crystal in its section: the nearest"); eq(of[c], "farther", "nearest in the section")
local n = left.count({ left = { a, b, c }, later = function(_, f) return f == c end }, of)
eq(n.far, 1, "counted"); eq(n.near, 1, "counted"); eq(n.farther, nil, "for later is not counted")
-- the real data
package.path = "mods/SecretSense/Scripts/?.lua;" .. package.path
local finds = require("finds").new(require("data"), dofile("mods/SecretSense/Scripts/config.lua").types)
finds:update({}); local total, all = 0, 0
for name, k in pairs(left.count(finds, left.assign(finds.finds, crystals))) do assert(crystals[name], name); total = total + k end
for _, f in ipairs(finds.left) do if not finds:later(f) then all = all + 1 end end
eq(total, all, "every find belongs to one crystal"); print("ok, " .. total .. " finds around the crystals")
