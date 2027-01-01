-- SecretSense: shows what is still to be found near you and in the area. The compass gives a direction, not the exact spot.
-- Read-only: it does not open, mark or change anything in the game or the save.
local UEHelpers = require("UEHelpers")
local cfg = require("config")
local finds = require("finds").new(require("data"), cfg.types)
local reach = require("reach")
local save = require("save")
local ui = require("ui")
local compass = require("compass")
local choices = require("choices")
local clues = require("clues").new(require("clue_texts"))

local function log(s) print("[SecretSense] " .. tostring(s) .. "\n") end

local shown = cfg.shown

local CHOICES = debug.getinfo(1, "S").source:match("^@(.*)[/\\]") .. "/../choices.txt"
local on = choices.load(CHOICES, cfg.compass) -- the types that count, for the compass and the verdict

-- The game keeps what is done as save IDs in the running save. Read again only when one was added,
-- or when a key came or went: a key taken out of its slot changes what is there, not how much.
local slotName, slotCount, taken
local function readSave()
    local slot = UEHelpers.GetEngine().GameInstance.ActiveSaveSlot
    if not slot:IsValid() then return false end
    local moved = finds:carry(save.carried(slot))
    local states, name = slot.SavableActorStates, slot:GetFullName()
    if name == slotName and #states == slotCount and not moved then return true end
    local got = save.taken(slot)
    if name ~= slotName then finds.opened = {} end
    finds:update(got)
    slotName, slotCount, taken = name, #states, got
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

-- After loading, the game's HUD fades and zooms in (its layer "Root"); while resting the whole HUD fades.
local function fadeWithHud()
    if not (hud and hud:IsValid()) then return end
    local layer = hud.Root
    ui.follow(layer:GetRenderOpacity() * hud:GetRenderOpacity(), layer.RenderTransform.Scale.X)
end

local statics = StaticFindObject("/Script/Engine.Default__GameplayStatics")

-- The find the compass points at, and the finds skipped in this section.
local target, targetRow, glow
local skipped, skippedIn = {}, nil
local me -- the player, only set while playing
local pawn, controller -- the same, only set while the marker may be shown

-- True when nothing that stops a person is between two points, for a ball of this radius in cm (0: a thin line).
local system = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local PERSON, NOBODY, BLACK = FName("Pawn"), {}, { R = 0, G = 0, B = 0, A = 0 }
local function clear(a, b, width)
    local from, to = { X = a.X, Y = a.Y, Z = a.Z }, { X = b.X, Y = b.Y, Z = b.Z }
    if width > 0 then
        return not system:SphereTraceSingleByProfile(me, from, to, width, PERSON, false, NOBODY, 0, {}, true, BLACK, BLACK, 0)
    end
    return not system:LineTraceSingleByProfile(me, from, to, PERSON, false, NOBODY, 0, {}, true, BLACK, BLACK, 0)
end

local MAPS = "/Game/RuinsLevel/Maps/"

-- Most secret doors open from one side only: the side they face. (The game's own check also wants the player to look
-- at the door, so it cannot be used here.) That side can be far wider than the room at the door, so the player must
-- also be able to walk up to it.
local front -- { of, k, x, y, z }: the place to stand at the one-way door that is near
local function frontOf(p)
    local way
    local f = finds:door_near(p, cfg.glow_m + (finds.door and 2 or 0), function(f)
        local door = StaticFindObject(MAPS .. f.u)
        if not (door and door:IsValid()) then return false end
        local v = door:GetActorForwardVector()
        if (p.X - f.x) * v.X + (p.Y - f.y) * v.Y <= 0 then return false end
        way = v
        return true
    end)
    if not f then return nil end
    if front and front.of == f then return front end
    return { of = f, x = f.x + 100 * way.X, y = f.y + 100 * way.Y, z = f.z }
end

-- Creatures run away. Their home in the level knows where the living one is. Killed counts as found right away.
-- Far from the player the game removes the creature. Until it is cleaned up, its home still knows it, but it claims to
-- be at 0, 0, 0: near there that gave a glow at nothing.
local HALF_HEIGHT = 46
local function track(f)
    local home = StaticFindObject(MAPS .. f.w)
    if home and home:IsValid() then
        local creature = home.CurrentManagedEnemy
        if creature:IsValid() and not creature.bActorIsBeingDestroyed then
            local at = creature:K2_GetActorLocation()
            return finds.move(f, { X = at.X, Y = at.Y, Z = at.Z - HALF_HEIGHT })
        end
    end
    finds.move(f, nil)
end

-- Is a find in the same space as the player? Worked out bit by bit over several frames, again when one of them has moved.
-- Keeps the last answer until there is a new one. s: { find, at, to, search, same }
local SEARCH_STEPS, STEPS_PER_FRAME = 400, 3
local function sameSpace(s, f, p)
    if f ~= s.find then s.find, s.at, s.search, s.same = f, nil, nil, false end
    if not f then return false end
    if f.k == "door" then return true end -- a secret door is a wall itself
    if not s.search and not (s.at and finds.distance({ x = s.at.X, y = s.at.Y, z = s.at.Z }, p) <= 1
                             and finds.distance(f, s.to) <= 1) then
        s.at, s.to = { X = p.X, Y = p.Y, Z = p.Z }, { X = f.x, Y = f.y, Z = f.z }
        s.search = reach.new(s.at, { x = f.x, y = f.y, z = f.z }, cfg.detour_m, SEARCH_STEPS)
    end
    if s.search then
        local answer = s.search:run(STEPS_PER_FRAME, clear)
        if answer ~= nil then s.same, s.search = answer, nil end
    end
    return s.same
end

local frontSpace = {}
local function checkDoor(p)
    finds.door = sameSpace(frontSpace, front, p) and front.of or nil
end

local function aim(p, m)
    if m ~= skippedIn then skipped, skippedIn = {}, m end
    local f, row, passed = finds:target(p, m, on, cfg.reach_m, skipped, target)
    if not f and passed then -- skipped them all: start over
        skipped = {}
        f, row = finds:target(p, m, on, cfg.reach_m, skipped)
    end
    if f ~= target then glow = false end
    target, targetRow = f, row
end

local targetSpace, told = {}, nil
local function mark(p)
    if not target or (target.u and target ~= finds.door) then return compass.mark(nil, cfg) end
    if target.w then track(target) end
    local d, dz = finds.distance(target, p), (target.z - p.Z) / 100
    local close = d <= cfg.glow_m + (glow and 2 or 0) -- a little slack, so it does not flicker at the edge
    glow = sameSpace(targetSpace, close and target or nil, p)
    compass.mark({ kind = targetRow, glow = glow, level = dz > cfg.level_m and "above" or dz < -cfg.level_m and "below" or nil }, cfg)
    if glow then
        if target ~= told then -- so a glow that seems wrong can be looked up afterwards
            told = target
            log(("glow: %s in %s at %.0f %.0f %.0f, %.1f m away"):format(target.k, target.m, target.x, target.y, target.z, d))
        end
        compass.bright(cfg.glow_from + (1 - cfg.glow_from) * math.max(0, math.min(1, (cfg.glow_m - d) / (cfg.glow_m - 2))))
    end
    if not glow then compass.turn(finds.bearing(target, p, controller:GetControlRotation().Yaw)) end
end

-- A find that should be behind a locked gate, but the player can walk up to it: then that gate is open after all.
local doubt, doubtSpace = nil, {}
local function checkDoubt(p)
    if not sameSpace(doubtSpace, doubt, p) then return end
    if finds:found_way(doubt) then finds:update(taken) end
    doubt = nil
end

-- The legend. While it is open the arrow keys pick a row, so the camera must not follow them.
local legend, picked = false, 1
local held -- the player controller whose camera is paused
local function holdCamera(hold)
    if hold and not held then
        held = UEHelpers.GetPlayerController()
        held:SetIgnoreLookInput(true)
    elseif not hold and held then
        if held:IsValid() then held:SetIgnoreLookInput(false) end
        held = nil
    end
end

-- Returns the section the player is in, or nil when not playing.
local function look()
    pawn, controller, me = nil, nil, nil
    local player = UEHelpers.GetPlayer()
    -- menus have a pawn too, but of another class
    if not (player:IsValid() and player:GetFullName():find("^FS_Full_PlayerChar")) then return nil end
    if player.IsDead then return nil end -- the game over screen
    if statics:IsGamePaused(player) or UEHelpers.GetPlayerController().bShowMouseCursor then return nil end
    if not hudShown() or not readSave() then return nil end
    me = player
    local p = me:K2_GetActorLocation()
    local m = currentSection(p, floorMap(me))
    for _, f in ipairs(finds.creatures) do track(f) end
    front = frontOf(p)
    checkDoor(p)
    doubt = finds:shut_near(p, cfg.glow_m)

    if shown then
        aim(p, m)
        pawn, controller = me, UEHelpers.GetPlayerController()
    end
    return m
end

-- The clue is about the find the compass points at. When it points at nothing: about one further away, or another area.
local about -- the find, or nil
local function clue(m)
    about = nil
    if not (pawn and m) then return nil end
    local p, other, count = pawn:K2_GetActorLocation(), nil, nil
    about = target
    if not about then about, other, count = finds:ahead(p, m, on) end
    if about then return clues:say(about, finds.distance(about, p), (about.z - p.Z) / 100) end
    local s = other and finds.sections[other]
    return clues:elsewhere(s and s.name .. (s.part and s.part ~= "" and ", " .. s.part or ""), count)
end

local function show(m)
    local text, n, count = clue(m)
    if legend then text = nil end
    local keys = text and ((count or 1) < 2 and cfg.clue_key .. " to hide"
        or ("%d of %d, %s for %s"):format(n, count, cfg.more_key, n < count and "more" or "the first"))
    compass.clue(text, keys, cfg)
    if not m then
        compass.verdict(nil, nil, nil, cfg)
        return compass.legend(nil, picked, on, cfg)
    end
    local v, s = finds:verdict(m, on), finds.sections[m]
    local line, more, done = finds.words(v)
    compass.verdict(line, more, done, cfg)
    compass.legend(legend and { name = s.name, part = s.part, rows = v.rows } or nil, picked, on, cfg)
end

local lastError
local function guarded(f)
    return function()
        local ok, err = pcall(f)
        if not ok and err ~= lastError then lastError = err; log("error: " .. tostring(err)) end
    end
end

local playing -- false in menus and cutscenes, where the keys do nothing
local refresh = guarded(function()
    local m = look()
    playing = m ~= nil
    legend = legend and playing and shown
    holdCamera(legend)
    show(shown and m or nil)
    if pawn then mark(pawn:K2_GetActorLocation()) else compass.mark(nil, cfg) end
    if playing then fadeWithHud() end
end)

-- Every frame: fade with the game's HUD, and turn the marker with the view.
local follow = guarded(function()
    if playing then fadeWithHud() end
    if front and me and me:IsValid() then checkDoor(me:K2_GetActorLocation()) end
    if doubt and me and me:IsValid() then checkDoubt(me:K2_GetActorLocation()) end
    if not (pawn and target) then return end
    if not (pawn:IsValid() and controller:IsValid()) then pawn = nil; return end
    mark(pawn:K2_GetActorLocation())
end)

local function onKey(name, f)
    RegisterKeyBind(Key[name], function() ExecuteInGameThread(guarded(function() if playing and f() ~= false then refresh() end end)) end)
end

onKey(cfg.key, function() shown, legend = not shown, false end)
onKey(cfg.legend_key, function()
    shown, legend = true, not legend
end)
onKey(cfg.skip_key, function()
    if not shown or not target then return false end
    skipped[target] = true
end)
if cfg.clue_key then
    onKey(cfg.clue_key, function()
        if not shown then return false end
        if not (legend and clues.on) then clues:toggle() end -- one that was behind the legend only comes back
        legend = false
    end)
    onKey(cfg.more_key, function()
        if not shown or legend then return false end
        clues:more(about)
    end)
end
local function step(by) return function()
    if not legend then return false end
    picked = (picked - 1 + by) % #compass.rows + 1
end end
onKey("UP_ARROW", step(-1))
onKey("DOWN_ARROW", step(1))
onKey("RETURN", function()
    if not legend then return false end
    local kind = compass.rows[picked]
    on[kind] = not on[kind]
    if not choices.save(CHOICES, on) then log("could not save " .. CHOICES) end
end)

-- Never LoopAsync: it runs Lua on a second thread that shares memory with the game thread, and that crashed the game.
LoopInGameThreadWithDelay(500, refresh)
LoopInGameThreadAfterFrames(1, follow)
log("loaded, " .. #finds.finds .. " finds, keys " .. cfg.key .. " " .. cfg.legend_key .. " " .. cfg.skip_key .. " " .. (cfg.clue_key and cfg.clue_key .. " " .. cfg.more_key or ""))
