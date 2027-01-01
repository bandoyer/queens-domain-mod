-- a second copy of the mod inside the console, with its keys callable: K.H(), K.L(), K.UP_ARROW() ...
K = {}
local real, names = RegisterKeyBind, {}
for n, v in pairs(Key) do names[v] = n end
RegisterKeyBind = function(v, f) K[names[v]] = f end
local dir = "Z:/home/dlb/.cache/queens-domain-test/game/QueensDomain/Binaries/Win64/ue4ss/Mods/SecretSense/Scripts/"
package.path = dir .. "?.lua;" .. package.path
for _, m in ipairs{ "ui", "compass", "finds", "reach", "choices", "config", "data", "clues", "clue_texts" } do package.loaded[m] = nil end
assert(loadfile(dir .. "main.lua"))()
RegisterKeyBind = real
