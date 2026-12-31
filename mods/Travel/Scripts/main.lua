-- Travel: a Travel button in the menu of every Crystal Monument. It opens the game's own list of crystals.
-- Only crystals you have found can be chosen. The travelling itself is all done by the game.
local UEHelpers = require("UEHelpers")
local cfg = require("config")

local function log(s) print("[Travel] " .. tostring(s) .. "\n") end

local COLLAPSED, SHOWN, UNTOUCHED = 1, 0, 3 -- widget visibility; UNTOUCHED lets the mouse through
local BUTTON = "/Game/UI/UI_Style/FS_Button.FS_Button_C"
local LIST = "/Game/UI/Menus/Teleporter/SaveTeleportUI.SaveTeleportUI_C"
local HERE = debug.getinfo(1, "S").source:match("^@(.*)[/\\]")
local umg = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")

local function live(o) return o ~= nil and o:IsValid() end
local function new(class, outer) return StaticConstructObject(StaticFindObject(class), outer) end

-- What is left around each crystal comes from the SecretSense mod, of the types that are on in its legend.
-- Without that mod the list just has no numbers.
local crystals, finds, belongs, save, chosen, left = require("crystals"), nil, nil, nil, nil, require("left")
if cfg.show_left then
    local ok, err = pcall(function()
        local dir = HERE .. "/../../SecretSense/Scripts/"
        local function theirs(name) return assert(loadfile(dir .. name .. ".lua"))() end
        local settings, choices = theirs("config"), theirs("choices")
        finds, save = theirs("finds").new(theirs("data"), settings.types), theirs("save")
        chosen = function() return choices.load(dir .. "../choices.txt", settings.compass) end
        belongs = left.assign(finds.finds, crystals)
    end)
    if not ok then finds = nil; log("no numbers in the list: " .. tostring(err)) end
end

local function visited(slot)
    local names, n = {}, 0
    slot.SavePointsVisited:ForEach(function(_, v) names[v:get():GetFName():ToString()] = true; n = n + 1 end)
    return names, n
end

-- The crystal the player stands at, if any.
local function crystalHere(me, metres)
    local p, best, bestD = me:K2_GetActorLocation(), nil, metres * 100
    for _, c in ipairs(FindAllOf("Checkpoint_C") or {}) do
        if live(c) and live(c.LocationData) then
            local at = c:K2_GetActorLocation()
            local d = math.sqrt((at.X - p.X) ^ 2 + (at.Y - p.Y) ^ 2 + (at.Z - p.Z) ^ 2)
            if d <= bestD then best, bestD = c, d end
        end
    end
    return best
end

-- The button: a copy of "Leave", placed above it.
local button -- { menu, o }
local function addButton(menu)
    local leave = menu.LeaveButton
    local row = leave:GetParent()        -- the box around the button
    local list = row:GetParent()
    local b = umg:Create(menu, StaticFindObject(BUTTON), UEHelpers.GetPlayerController())
    b:SetStyle(leave.Style)
    b.SpecialSounds = true
    -- Enter and the gamepad do not go through BP_OnClicked by themselves, only the mouse does.
    b.OnButtonBaseClicked:Add(b, FName("BP_OnClicked"))
    local back = new("/Script/UMG.Border", b)
    back:SetBrushColor({ R = 1, G = 1, B = 1, A = 0 })
    back:SetPadding({ Left = 0, Top = 0, Right = 0, Bottom = 0 })
    back:SetVerticalAlignment(2) -- in the middle
    local text = new("/Script/CommonUI.CommonTextBlock", b)
    local theirs = leave.Subcontent:GetChildAt(0):GetChildAt(0)
    text:SetStyle(theirs.Style)
    text:SetText(FText(cfg.label))
    text:SetJustification(1) -- centred
    back:SetContent(text)
    back:SetVisibility(UNTOUCHED)
    b.Subcontent:SetContent(back)
    local box = new("/Script/UMG.SizeBox", list)
    box:SetMinDesiredHeight(row.MinDesiredHeight)
    box:SetContent(b)
    -- A list only grows at its end, so take Leave out and put it back below. The frame grows along.
    row:RemoveFromParent()
    list:AddChildToVerticalBox(box)
    list:AddChildToVerticalBox(row)
    return b
end

-- The list of crystals: leave out unknown ones, and say what is left and where you are.
local function note(entry, words)
    local canvas = entry.SelectBorder:GetParent()
    local t = new("/Script/UMG.TextBlock", canvas)
    t.Font.FontObject, t.Font.Size = entry.Name.Font.FontObject, entry.Name.Font.Size
    t:SetColorAndOpacity({ SpecifiedColor = { R = 0.55, G = 0.56, B = 0.60, A = 1 }, ColorUseRule = 0 })
    t:SetText(FText(words))
    t:SetVisibility(UNTOUCHED)
    local slot = canvas:AddChildToCanvas(t)
    slot:SetAnchors({ Minimum = { X = 1, Y = 0.5 }, Maximum = { X = 1, Y = 0.5 } })
    slot:SetAlignment({ X = 1, Y = 0.5 })
    slot:SetAutoSize(true)
    slot:SetPosition({ X = -24, Y = 0 })
end

local function dress(ui, me, slot)
    local known, counts = visited(slot), nil
    if finds then
        finds:update(save.taken(slot))
        finds:carry(save.carried(slot))
        counts = left.count(finds, belongs, chosen()) -- read again each time: the legend may have changed
    end
    local here = crystalHere(me, 5)
    here = here and here.LocationData:GetFName():ToString()
    for i = 0, ui.DestBox:GetChildrenCount() - 1 do
        local e = ui.DestBox:GetChildAt(i)
        if live(e.AreaData) then
            local name = e.AreaData:GetFName():ToString()
            if not known[name] then
                if cfg.hide_unknown then e:SetVisibility(COLLAPSED) end
            else
                local words = counts and crystals[name] and left.words(counts, name)
                if name == here then words = words and "here,  " .. words or "you are here" end
                if words then note(e, words) end
            end
        end
    end
end

-- Someone who still holds Enter must not pick the first crystal by accident. The list ignores choices made too soon after
-- its OpenTime, so put that in the future until the key is let go: no key press for a moment.
local HELD_FIRST, HELD_NEXT = 0.7, 0.2 -- seconds: before a held key starts to repeat, and between repeats
local hold -- { ui, opened, till }
local function holdList(ui)
    hold = { ui = ui, opened = ui.OpenTime, till = os.clock() + HELD_FIRST }
    ui.OpenTime = ui.OpenTime + 1000
end
local function keyInList() if hold then hold.till = math.max(hold.till, os.clock() + HELD_NEXT) end end
local function release()
    if not hold or os.clock() < hold.till then return end
    if live(hold.ui) then hold.ui.OpenTime = hold.opened end
    hold = nil
end

-- What is going on: nil, "closing" (the menu, before the list opens), "list" or "going".
local step, since, dressed
local function go(s) step, since = s, os.clock() end

local player -- looked up again only when it is gone, which is after loading
local function currentPlayer()
    if live(player) then return player end
    player, button, step = nil, nil, nil
    local p = UEHelpers.GetPlayer()
    if p:IsValid() and p:GetFullName():find("^FS_Full_PlayerChar") then player = p end -- menus have another class
    return player
end

local function frame()
    local me = currentPlayer()
    if not me then return end
    local menu, ui = me.CurrentSaveMenu, me.ActiveSaveTPUI

    -- Forget the button when its menu closes. A new menu can get the same address as the old one, so that is no way to tell.
    local menuOpen, listOpen = live(menu) and menu:IsInViewport(), live(ui) and ui:IsInViewport()
    if menuOpen and step == "list" then go(nil) end
    if not menuOpen then button = nil
    elseif not step and not (button and button.menu == menu:GetAddress()) then
        local slot = UEHelpers.GetEngine().GameInstance.ActiveSaveSlot
        local _, n = visited(slot)
        button = { menu = menu:GetAddress() }
        if n > 1 and not me.TeleportingDisabled then button.o = addButton(menu) end
    end

    if step == "closing" then
        if not menuOpen then
            -- right after travelling the game wants a few seconds of rest
            if me:CanUseTeleportItem() then me:OpenSaveTPUI(); go("list") elseif os.clock() - since > 5 then go(nil) end
        end
    elseif step == "list" then
        if me.Teleporting then go("going")
        elseif listOpen then since = os.clock()
        elseif os.clock() - since > 1 then go(nil) end -- closed without choosing; the game keeps the closed list for a while
    elseif step == "going" then
        if not me.Teleporting and not me.QuickTeleporting then
            local c = crystalHere(me, 5)
            if c and cfg.return_here then me:SetSaveCheckpoint(c) end
            log(c and "arrived at " .. c.LocationData:GetFName():ToString() or "arrived, but not at a crystal")
            go(nil)
        elseif os.clock() - since > 30 then go(nil) end
    end

    if listOpen then
        if dressed ~= ui:GetAddress() and ui.DestBox:GetChildrenCount() > 1 then
            dressed = ui:GetAddress()
            if step == "list" then holdList(ui) end
            dress(ui, me, UEHelpers.GetEngine().GameInstance.ActiveSaveSlot)
        end
    else
        dressed = nil
    end
    release()
end

local lastError
local function guarded(f)
    return function(...)
        local ok, err = pcall(f, ...)
        if not ok and err ~= lastError then lastError = err; log("error: " .. tostring(err)) end
    end
end

-- The game loads its menus only when it needs them, so wait for that before listening to them.
local listening = false
local function listen()
    if listening or not (StaticFindObject(BUTTON):IsValid() and StaticFindObject(LIST):IsValid()) then return end
    listening = true
    RegisterHook(BUTTON .. ":BP_OnClicked", guarded(function(self)
        if step or not (button and live(button.o)) or self:get():GetAddress() ~= button.o:GetAddress() then return end
        local menu = player.CurrentSaveMenu
        if live(menu) then go("closing"); menu:Close() end
    end))
    RegisterHook(LIST .. ":OnPreviewKeyDown", keyInList)
    log("ready")
end

LoopInGameThreadAfterFrames(1, guarded(function() listen(); frame() end))
log("loaded")
