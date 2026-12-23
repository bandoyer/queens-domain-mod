-- SecretSense: shows what is still to be found near you and in the area, never exactly where.
-- Read-only: it does not open, mark or change anything in the game or the save.
local UEHelpers = require("UEHelpers")
local cfg = require("config")
local finds = require("finds").new(require("data"), cfg.types)
local panel = require("panel")

local function log(s) print("[SecretSense] " .. tostring(s) .. "\n") end

local MODES = { small = "detailed", detailed = "hidden", hidden = "small" }
local mode = cfg.start

local function id(g)
    return string.format("%08X%08X%08X%08X", g.A & 0xFFFFFFFF, g.B & 0xFFFFFFFF, g.C & 0xFFFFFFFF, g.D & 0xFFFFFFFF)
end

-- The game keeps what is done as save IDs in the running save. Read again only when one was added.
local slotName, slotCount
local function readSave()
    local slot = UEHelpers.GetEngine().GameInstance.ActiveSaveSlot
    if not slot:IsValid() then return false end
    local states, name = slot.SavableActorStates, slot:GetFullName()
    if name == slotName and #states == slotCount then return true end
    local got = {}
    states:ForEach(function(k, v) if v:get() ~= 0 then got[id(k:get())] = true end end)
    finds:update(got)
    slotName, slotCount = name, #states
    return true
end

local function floorMap(pawn)
    local base = pawn.BasedMovement.MovementBase
    return base:IsValid() and base:GetFullName():match("/([^/%.]+)%.[^/]*:PersistentLevel") or nil
end

-- A new section must hold for a few looks, so the title does not flicker on a border.
local section, candidate, looks
local function currentSection(p, floor)
    local now = finds:section(p, floor)
    if now == section then candidate = nil
    elseif now ~= candidate then candidate, looks = now, 1
    else
        looks = looks + 1
    end
    if not section or (candidate and looks >= 4) then section, candidate = now, nil end
    return section
end

-- The game hides its own HUD in cutscenes and photo mode; follow it.
local hud
local function hudShown()
    if not (hud and hud:IsValid() and hud:IsInViewport()) then
        hud = nil
        for _, h in ipairs(FindAllOf("FS_PlayerHUD_C") or {}) do
            if h:IsValid() and h:IsInViewport() then hud = h end
        end
    end
    return hud ~= nil and hud:IsVisible()
end

local statics = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local toast, toastUntil = nil, 0
local wasLeft, wasSection

local function look()
    local pawn = UEHelpers.GetPlayer()
    -- menus have a pawn too, but of another class
    if not (pawn:IsValid() and pawn:GetFullName():find("^FS_Full_PlayerChar")) then return nil end
    if statics:IsGamePaused(pawn) or UEHelpers.GetPlayerController().bShowMouseCursor then return nil end
    if not hudShown() or not readSave() then return nil end
    local p = pawn:K2_GetActorLocation()
    local m = currentSection(p, floorMap(pawn))
    local c, s = finds.count[m], finds.sections[m]
    local rows, laterNear = finds:around(p, cfg)

    if m == wasSection and wasLeft > 0 and c.left == 0 then
        toast, toastUntil = c.later > 0 and "Area cleared for now" or "Area cleared", os.clock() + cfg.cleared_seconds
        log("cleared " .. m)
    elseif toast and os.clock() > toastUntil then
        toast = nil
    end
    wasSection, wasLeft = m, c.left
    return { name = s.name, part = s.part, found = c.found, left = c.left, later = c.later, kinds = c.kinds,
             rows = rows, laterNear = laterNear, toast = toast }
end

local lastError
local function refresh()
    local ok, err = pcall(function() panel.draw(look(), mode, cfg) end)
    if not ok and err ~= lastError then lastError = err; log("error: " .. tostring(err)) end
end

RegisterKeyBind(Key[cfg.key], function() ExecuteInGameThread(function() mode = MODES[mode]; refresh() end) end)
-- Never LoopAsync: it runs Lua on a second thread that shares memory with the game thread, and that crashed the game.
LoopInGameThreadWithDelay(500, refresh)
log("loaded, " .. #finds.finds .. " finds, key " .. cfg.key)
