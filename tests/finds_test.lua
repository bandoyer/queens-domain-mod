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

-- how many are left and for later in a section, with every type on
local every = {}; for k in pairs(cfg.compass) do every[k] = true end
local function left(finds, m) return finds:verdict(m, every).now end
local function later(finds, m) return finds:verdict(m, every).later end

f:update({}); eq(left(f, "A"), 2, "closed chest hides its contents"); eq(later(f, "A"), 1, "tagged later")
f:update({ c1 = true }); eq(left(f, "A"), 2, "contents count once the chest is open"); eq(f:verdict("A", every).rows.supply, 1, "leftover")
f:update({ c1 = true, s1 = true, x = true }); eq(left(f, "A"), 1, "one switch is not enough")
f:update({ c1 = true, s1 = true, x = true, y = true }); eq(left(f, "A"), 0, "both switches open the door"); eq(left(f, "B"), 1, "other section untouched")

eq(f:section(at, "B"), "B", "floor decides"); eq(f:section(at, "terrain"), "A", "nearest decides outdoors")
local only = Finds.new(world, { chest = true }); only:update({}); eq(left(only, "A"), 1, "ignored types")

-- the verdict: section A has a chest with gear, one with coins, one with gear for later, an unknown one, and loose finds
local vw = { sections = { A = { name = "A" } }, finds = {
    { k = "chest", m = "A", x = 0, y = 0, z = 0, g = { "good" } }, { k = "gear", m = "A", x = 0, y = 0, z = 0, g = { "g1" }, i = { "good" } },
    { k = "crate", m = "A", x = 0, y = 0, z = 0, g = { "poor" } }, { k = "coin", m = "A", x = 0, y = 0, z = 0, g = { "p1" }, i = { "poor" } },
    { k = "chest", m = "A", x = 0, y = 0, z = 0, g = { "wait" } }, { k = "gear", m = "A", x = 0, y = 0, z = 0, g = { "w1" }, i = { "wait" }, l = true },
    { k = "chest", m = "A", x = 0, y = 0, z = 0, g = { "unknown" } }, { k = "supply", m = "A", x = 0, y = 0, z = 0, g = { "orb" }, o = true },
    { k = "key", m = "A", x = 0, y = 0, z = 0, g = { "key" } },
} }
local vf = Finds.new(vw, types)
local function says(got, choice)
    local set = {}; for _, g in ipairs(got) do set[g] = true end
    vf:update(set); local v = vf:verdict("A", choice or cfg.compass); local line, more, done = Finds.words(v)
    return line .. "/" .. more .. "/" .. tostring(done), v
end
local said, v = says({}); eq(said, "3 worth finding/+1 for later/false", "what is in a chest decides; unknown contents count")
eq(v.rows.chest, 2, "chests worth opening now"); eq(v.rows.orb, 1, "types that are off are counted in their row"); eq(v.rows.coin, nil, "still in the crate")
eq(says({ "good", "g1", "unknown", "key" }), "Done for now/1 for later/true", "only finds for later")
eq(says({ "good", "g1", "unknown", "key", "wait", "w1" }), "Done here/only small stuff left/true", "small stuff does not hold you")
eq(says({ "good", "g1", "unknown", "key", "wait", "w1" }, every), "2 worth finding//false", "unless it is switched on")
eq(says({ "good", "g1", "unknown", "wait", "w1" }, { orb = false }), "Done here/the rest is switched off/true", "a key is not small stuff")
eq(says({ "good", "g1", "poor", "p1", "unknown", "key", "wait", "w1", "orb" }), "Done here/everything found/true", "nothing left at all")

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

-- one-way doors and doors opened by switches
local dw = { sections = { A = { name = "A" } }, finds = {
    { k = "door", m = "A", x = 300, y = 0, z = 0, g = { "wrong" }, u = "1" }, { k = "door", m = "A", x = 500, y = 0, z = 0, g = { "right" }, u = "2" },
    { k = "door", m = "A", x = 400, y = 0, z = 0, g = { "lever" }, s = { { "x" } }, n = 1 }, { k = "gear", m = "A", x = 3000, y = 0, z = 0, g = { "gear" } },
} }
local df = Finds.new(dw, types); df:update({}); eq(left(df, "A"), 4, "they stay on the area's count")
local function pick() return df:target(at, "A", cfg.compass, 100, {}).g[1] end
eq(pick(), "gear", "no marker to a door that cannot be opened from here")
local function opens(d) return d.u == "2" end
eq(df:door_near(at, 10, opens), dw.finds[2], "the near one on the wrong side is passed over"); eq(df:door_near(at, 4, opens), nil, "too far")
df.door = dw.finds[2]; eq(pick(), "right", "pointed at once the player can walk up to it")
df:update({ right = true }); eq(df:door_near(at, 10, opens), nil, "opened")

-- locked gates: 1 is behind a gate with two keys, 2 behind another gate further in
local gw = { sections = { A = { name = "A" } }, finds = {
    { k = "upgrade", m = "A", x = 500, y = 0, z = 0, g = { "u" }, r = 1 }, { k = "coin", m = "A", x = 600, y = 0, z = 0, g = { "c" }, r = 2 },
    { k = "gear", m = "A", x = 5000, y = 0, z = 0, g = { "open" } },
}, gates = { { t = { 0, 1 }, g = { "gate" }, o = { { g = { "k1" } }, { g = { "k2" } } }, n = 2 }, { t = { 1, 2 }, g = { "inner" } } } }
local gf = Finds.new(gw, types); on = cfg.compass
local function first(got) gf:update(got); local x = gf:target(at, "A", on, 100, {}); return x and x.g[1] end
eq(first({}), "open", "nothing behind a locked gate"); eq(left(gf, "A"), 1, "left"); eq(later(gf, "A"), 2, "for later")
eq(first({ k1 = true }), "open", "one key is not enough"); eq(first({ k1 = true, k2 = true }), "u", "both keys"); eq(later(gf, "A"), 1, "inner gate still shut")
eq(first({ gate = true }), "u", "the gate itself is saved"); first({ inner = true }); eq(later(gf, "A"), 2, "the inner gate alone opens nothing")
first({ gate = true, inner = true }); eq(later(gf, "A"), 0, "all open")
first({ c = true }); eq(later(gf, "A"), 1, "taken from there, so that space is open")
first({}); eq(gf:shut_near(at, 10), gw.finds[1], "nearest shut find"); eq(gf:shut_near(at, 3), nil, "none that near")
eq(gf:found_way(gw.finds[1]), true, "walked in"); eq(gf:found_way(gw.finds[3]), false, "never shut"); first({}); eq(gf:later(gw.finds[1]), false, "stays open"); eq(gf:shut_near(at, 10), gw.finds[2], "the inner one is still shut")

-- what opens a gate: a key the player carries, a lever that can be walked up to, or keys that can be taken out again
local ow = { sections = { A = { name = "A" } }, finds = {}, keys = { c = { "K1", "K2", "K3" }, g = { "slot1", "slot2", "slot3" } }, gates = {
    { t = { 0, 1 }, g = { "door" }, o = { { c = "Item" } }, n = 1 }, -- asks for an item
    { t = { 0, 2 }, g = { "two" }, o = { { c = "A", g = { "inA" } }, { c = "B", g = { "inB" } } }, n = 2 }, -- two items, put in one by one
    { t = { 0, 3 }, g = { "lever" }, o = { { g = { "pull" }, v = 0 } }, n = 1 }, -- lever outside
    { t = { 0, 4 }, g = { "behind" }, o = { { g = { "pull2" }, v = 4 } }, n = 1 }, -- lever on the far side
    { t = { 0, 5 }, g = { "deep" }, o = { { g = { "pull3" }, v = 1 } }, n = 1 }, -- lever behind the first door
    { t = { 0, 6 }, g = { "keys2" }, loose = true, n = 2 }, { t = { 0, 7 }, g = { "keys3" }, loose = true, n = 3 },
} }
for r = 1, 7 do ow.finds[r] = { k = "gear", m = "A", x = 0, y = 0, z = 0, g = { "f" .. r }, r = r } end
local of = Finds.new(ow, types)
local function open_now() local t = {}; for r, d in ipairs(ow.finds) do if not of:later(d) then t[#t + 1] = r end end; return table.concat(t, " ") end
of:update({}); eq(open_now(), "3", "only the gate whose lever is in reach")
eq(of:carry({ Item = 1, Herb = 4 }), true, "a key is news"); eq(open_now(), "1 3 5", "the item opens its door, and the lever behind it is in reach")
eq(of:carry({ Item = 1, Herb = 3 }), false, "a herb is not"); of:carry({}); eq(open_now(), "3", "the item is gone")
of:carry({ A = 1 }); eq(open_now(), "3", "one of two"); of:update({ inA = true }); of:carry({ B = 1 }); eq(open_now(), "2 3", "one put in, one carried")
local inner = Finds.new({ sections = { A = {} }, keys = { c = { "K1", "K3" }, g = {} }, finds = { { k = "gear", m = "A", x = 0, y = 0, z = 0, g = { "in" }, r = 1 } },
    gates = { { t = { 0, 1 }, g = { "front" }, loose = true, n = 3 }, { t = { 0, 1, 2 }, g = { "back" }, loose = true, n = 2, v = { 1 } } } }, types)
inner:update({}); inner:carry({ K1 = 1, K3 = 1 }); eq(inner:later(inner.finds[1]), true, "its slots are on the inside")
inner:update({ front = true }); eq(inner.free[2], true, "from the inside it opens")
of:update({}); of:carry({ K1 = 1 }); eq(open_now(), "3", "one loose key for two slots"); of:carry({ K1 = 1, K3 = 1 }); eq(open_now(), "3 6", "two of them")
of:carry({ K1 = 1 }); of:update({ slot2 = true }); eq(open_now(), "3 6", "one sits in another gate and can be fetched")
of:update({ slot2 = true, slot3 = true }); eq(open_now(), "3 6 7", "all three")

-- too far: for later until the player has the dashes for it, or can fly
local far = Finds.new({ sections = { A = { name = "A" } }, finds = {
    { k = "relic", m = "A", x = 200, y = 0, z = 0, g = { "gap" }, d = 5 }, { k = "relic", m = "A", x = 300, y = 0, z = 0, g = { "roof" }, d = 99 }, { k = "relic", m = "A", x = 900, y = 0, z = 0, g = { "near" } },
} }, types); far:update({})
local function reach_with(items) far:carry(items); return left(far, "A") end
eq(reach_with({}), 1, "no gems"); eq(reach_with({ FlyingSwordChargeRelic = 4 }), 1, "one short"); eq(reach_with({ FlyingSwordChargeRelic = 5 }), 2, "enough dashes")
eq(reach_with({ FlyingSwordChargeRelic = 3, StrangeMushroom = 1 }), 3, "flying"); eq(later(far, "A"), 0, "nothing left for later")

-- locked chests: for later until the player carries the key, and again when it is used up on another chest
local kw = { sections = { A = { name = "A" } }, finds = {
    { k = "chest", m = "A", x = 200, y = 0, z = 0, g = { "locked" }, c = "Key_1" }, { k = "gear", m = "A", x = 200, y = 0, z = 0, g = { "g1" }, i = { "locked" } },
    { k = "chest", m = "A", x = 400, y = 0, z = 0, g = { "twin" }, c = "Key_1" }, { k = "gear", m = "A", x = 3000, y = 0, z = 0, g = { "open" } },
} }
local kf = Finds.new(kw, types); on = cfg.compass; kf:update({})
local function near() return kf:target(at, "A", on, 100, {}).g[1] end
eq(near(), "open", "no marker to a chest without its key"); eq(left(kf, "A"), 1, "not worth finding yet"); eq(later(kf, "A"), 2, "for later")
eq(kf:verdict("A", on).rows.chest, nil, "not in the legend's count"); kf:carry({ Key_2 = true }); eq(near(), "open", "another key")
kf:carry({ Key_1 = true }); eq(near(), "locked", "the key opens it"); eq(later(kf, "A"), 0, "both can be opened")
kf:update({ locked = true }); kf:carry({}); eq(kf:verdict("A", on).rows.gear, 2, "what is in the open chest counts"); eq(later(kf, "A"), 1, "the key is used up")

-- walls: a flat world of boxes. clear() samples the line.
local Reach = require("reach")
local function world_of(walls) return function(a, b)
    for i = 0, 40 do
        local t = i / 40; local x, y, z = a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t
        if z < 0 or z > 400 then return false end
        for _, w in ipairs(walls) do if x > w[1] and x < w[2] and y > w[3] and y < w[4] then return false end end
    end
    return true
end end
local function walk(walls, find, steps)
    local r, n = Reach.new({ X = 0, Y = 0, Z = 90 }, find, cfg.detour_m, steps or 400), 0
    while true do
        n = n + 1; local a = r:run(3, world_of(walls)); if a ~= nil then return a, n end
        assert(n < 400, "never ends")
    end
end
local spot = { x = 700, y = 0, z = 0 }
local ok, n = walk({}, spot); eq(ok, true, "open floor"); assert(n < 6, "open floor is quick")
eq(walk({ { 300, 330, -3000, 3000 } }, spot), false, "another room"); eq(walk({ { 300, 330, -3000, 150 } }, spot), true, "round a corner")
eq(walk({ { 300, 330, -3000, 1500 } }, spot), false, "too long a way round")
eq(walk({ { 400, 1000, -300, -200 }, { 400, 1000, 200, 300 }, { 400, 430, -300, 300 }, { 970, 1000, -300, 300 } }, spot), false, "sealed cell")

-- a creature takes its find along and goes back home
local roam = Finds.new({ sections = { A = {}, B = {} }, finds = { { k = "relic", m = "A", x = 0, y = 0, z = 0, g = { "L" }, w = "home" }, { k = "relic", m = "B", x = 5000, y = 0, z = 0, g = { "M" } } } }, types)
local lizard = roam.creatures[1]; eq(#roam.creatures, 1, "creatures"); roam:update({})
Finds.move(lizard, { X = 4000, Y = 300, Z = -200 }); eq(lizard.x, 4000, "moved"); eq(roam:section({ X = 100, Y = 0, Z = 0 }), "A", "its section stays")
eq(roam:target({ X = 4000, Y = 300, Z = 0 }, "A", { relic = true }, 10, {}), lizard, "the compass follows")
Finds.move(lizard, { X = 4100, Y = 300, Z = -200 }); Finds.move(lizard, nil); eq(lizard.x, 0, "back home"); eq(lizard.z, 0, "back home")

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
    assert(not d.r or d.r > 0, "space")
    assert(types[d.k] ~= nil, "unknown type " .. d.k); assert(data.sections[d.m], "unknown section " .. d.m)
end
real:update(all)
eq(#real.left, 0, "all found"); for m in pairs(data.sections) do eq(Finds.words(real:verdict(m, every)), "Done here", "all found in " .. m) end
local locked, keys = 0, {}; for _, d in ipairs(data.finds) do if d.c then eq(d.k, "chest", "only chests ask for a key"); locked = locked + 1; keys[d.c] = true end end
eq(locked, 9, "locked chests in the game")
real:update({}); for _, d in ipairs(data.finds) do if d.c then eq(real:later(d), true, "locked without its key") end end; real:carry(keys)
local shut = 0; for _, d in ipairs(data.finds) do if real:later(d) and not d.l then shut = shut + 1 end end
assert(shut > 0, "no finds behind locked gates"); local open = {}
for _, g in ipairs(data.gates) do for _, i in ipairs(g.g) do open[i] = true end; for _, o in ipairs(g.o or {}) do for _, i in ipairs(o.g or {}) do open[i] = true end end; assert(#g.t > 1) end
for _, g in ipairs(data.gates) do assert(#g.g > 0 or g.o, "a gate nothing can open"); assert(not (g.o or g.loose) or g.n <= #(g.o or data.keys.c), "asks for more than there is") end
keys.FlyingSwordChargeRelic, keys.StrangeMushroom = 5, 1; real:carry(keys)
real:update(open); for _, d in ipairs(data.finds) do eq(real:later(d), d.l or false, "every gate opens") end
-- a find behind a sealed wall waits for exactly the item that wall asks for; one that is too far waits for enough gems
real:update({}); local sealed, far = 0, 0
for _, g in ipairs(data.gates) do
    if g.o and #g.o == 1 and g.o[1].c and g.n == 1 and #g.t == 2 and g.t[1] == 0 then
        for _, d in ipairs(data.finds) do
            if d.r == g.t[2] and not (d.l or d.c or d.d) then
                sealed = sealed + 1; real:carry({ Other_Item = 1 }); eq(real:later(d), true, "sealed without its item")
                real:carry({ [g.o[1].c] = 1 }); eq(real:later(d), false, "the item opens it")
            end
        end
    end
end
for _, d in ipairs(data.finds) do
    if d.d and not d.r then
        far = far + 1; real:carry({ FlyingSwordChargeRelic = d.d - 1 }); eq(real:later(d), true, "one gem short"); real:carry({ StrangeMushroom = 1 }); eq(real:later(d), false, "can fly")
        if d.d < 99 then real:carry({ FlyingSwordChargeRelic = d.d }); eq(real:later(d), false, "enough gems") end
    end
end
assert(sealed >= 10, "sealed walls"); eq(far, 16, "finds that are too far")
print(shut .. " finds behind locked gates"); print("ok, " .. #data.finds .. " finds, " .. ids .. " save IDs")
