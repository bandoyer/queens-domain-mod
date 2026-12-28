-- What is done, as the game keeps it: save IDs in the running save. Also used by the Travel mod.
local M = {}

local function id(g)
    return string.format("%08X%08X%08X%08X", g.A & 0xFFFFFFFF, g.B & 0xFFFFFFFF, g.C & 0xFFFFFFFF, g.D & 0xFFFFFFFF)
end

-- The set of save IDs that are done.
function M.taken(slot)
    local got = {}
    slot.SavableActorStates:ForEach(function(k, v) if v:get() ~= 0 then got[id(k:get())] = true end end)
    return got
end

return M
