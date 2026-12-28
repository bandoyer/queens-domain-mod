-- AutoSave: saves progress while you play. After a death you are back at your last crystal, but keep what you found.
-- It uses the game's own save function. The place you return to is only ever set by the game, at a crystal.
local UEHelpers = require("UEHelpers")
local cfg = require("config")

local function log(s) print("[AutoSave] " .. tostring(s) .. "\n") end

local SAVES = debug.getinfo(1, "S").source:match("^@(.*)[/\\]") .. "/../saves/"
local statics = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local utils = StaticFindObject("/Script/QueensDomain.Default__BlueprintUtils")

-- Only while really playing: not in menus, a locked arena or a no-save zone, and not in mid-air.
local function canSave(me, game, slot)
    if statics:IsGamePaused(me) or UEHelpers.GetPlayerController().bShowMouseCursor then return false end
    if me.IsDead or me.Health <= 0 or me.Resting or me.Teleporting or me.QuickTeleporting or me.ActivelyResettingFromDeathPit then return false end
    if not me.LoadingScreenIsFinished or me.CharacterMovement:IsFalling() then return false end
    if game.SuspendIsBlocked > 0 or slot.CurrentLockInID:ToString() ~= "None" then return false end
    return slot.HasEverSaved
end

-- saves/state.txt: how many copies were made, and the play time of the last save this mod wrote.
local copies, mine
local function readState()
    local f = io.open(SAVES .. "state.txt", "r")
    if not f then copies, mine = 0, -1; return end
    copies, mine = f:read("n", "n")
    f:close()
    copies, mine = copies or 0, mine or -1
end
local function writeState()
    local f = assert(io.open(SAVES .. "state.txt", "w"), "cannot write to " .. SAVES)
    f:write(string.format("%d %.3f\n", copies, mine))
    f:close()
end

-- Before writing over a save made at a crystal: keep a copy of it.
local function keepCrystalSave(slot, index)
    if math.abs(slot.LastRealSavePlaytime - mine) < 0.01 then return end -- the last save is one of ours
    local path = utils:GetSaveSlotName(index, false, false, false, 0, 0):ToString():gsub("^FULLPATH:", "")
    local from = assert(io.open(path, "rb"), "cannot find the game's save")
    local all = from:read("a")
    from:close()
    local name = string.format("World%d_crystal_%d.sav", index, copies % cfg.keep + 1)
    local to = assert(io.open(SAVES .. name, "wb"), "cannot write to " .. SAVES)
    to:write(all)
    to:close()
    copies = copies + 1
    log("kept your crystal save as " .. name)
end

local function save(me, game, slot)
    keepCrystalSave(slot, game:GetActiveSaveSlotIndex())
    me:Player_WriteStatusToSave()
    -- a crystal heals; without this you would come back with the health you had just before you died
    slot.CurrentPlayerHealth = me.CachedHP
    slot.MagicFireApplied, slot.MagicFireDamagePool = false, 0
    slot.MagicRotApplied, slot.MagicRotRemaining = false, 0
    game:GI_SaveGameToDisk()
    mine = slot.LastRealSavePlaytime
    writeState()
end

local lastSave, lastCount, lastSlot = os.clock(), nil, nil
local function look()
    local me = UEHelpers.GetPlayer()
    if not (me:IsValid() and me:GetFullName():find("^FS_Full_PlayerChar")) then return end
    local game = UEHelpers.GetEngine().GameInstance
    local slot = game.ActiveSaveSlot
    if not slot:IsValid() then return end
    local count, name = #slot.SavableActorStates, slot:GetFullName()
    if name ~= lastSlot then lastSlot, lastCount, lastSave = name, count, os.clock() end -- just loaded
    local since = os.clock() - lastSave
    if since < (count ~= lastCount and cfg.after_find_s or cfg.every_s) or not canSave(me, game, slot) then return end
    lastSave, lastCount = os.clock(), count
    save(me, game, slot)
    log(string.format("saved, %.0f ms", (os.clock() - lastSave) * 1000))
end

readState()
local lastError
LoopInGameThreadWithDelay(1000, function()
    local ok, err = pcall(look)
    if not ok and err ~= lastError then lastError = err; log("error: " .. tostring(err)) end
end)
log("loaded")
