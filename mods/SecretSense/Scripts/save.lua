-- What is done and what the player carries, as the game keeps it in the running save. Also used by the Travel mod.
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

-- The items the player has now: name of their data -> how many. What was used up stays in the save with a count of 0.
function M.carried(slot)
    local has = {}
    slot.InventoryContents:ForEach(function(k, v)
        local item = k:get()
        if v:get() > 0 and item:IsValid() then has[item:GetFName():ToString()] = v:get() end
    end)
    return has
end

return M
