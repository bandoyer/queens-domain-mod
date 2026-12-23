-- SecretSense: tells you whether an unopened secret door is near, never which wall it is.
-- Read-only: it does not open, mark or change anything in the game.
local UEHelpers = require("UEHelpers")
local cfg = require("config")

local function log(s) print("[SecretSense] " .. tostring(s) .. "\n") end

local TEXT = {
    none  = "Nothing hidden close by",
    near  = "Something is hidden nearby",
    close = "Something is hidden very close",
}

-- Levels that are not streamed in leave their doors at the world origin.
local function isPlaced(l) return l.X ~= 0 or l.Y ~= 0 or l.Z ~= 0 end

local function sense()
    local pawn = UEHelpers.GetPlayer()
    if not pawn:IsValid() then return nil end
    local walls = FindAllOf("SecretWall_C") or {}
    if #walls == 0 then return nil end -- menus and loading screens
    local p = pawn:K2_GetActorLocation()
    local answer = "none"
    for _, wall in ipairs(walls) do
        -- Doors the game does not count as secrets are ordinary gates and puzzle doors.
        if wall:IsValid() and not wall.Opened and not wall["Don'tCountForAchievement"] then
            local l = wall:K2_GetActorLocation()
            if isPlaced(l) and math.abs(l.Z - p.Z) <= cfg.height_m * 100 then
                local d = math.sqrt((l.X - p.X) ^ 2 + (l.Y - p.Y) ^ 2) / 100
                if d <= cfg.near_m then
                    if d <= cfg.close_m then return "close" end
                    answer = "near"
                end
            end
        end
    end
    return answer
end

local function class(name) return StaticFindObject("/Script/UMG." .. name) end

local widget, textBlock
local function ensureWidget()
    if widget and widget:IsValid() and widget:IsInViewport() then return true end
    -- Not UEHelpers.GetGameInstance(): in the game world it can return a second instance with no viewport.
    local owner = UEHelpers.GetEngine().GameInstance
    if not owner:IsValid() then return false end
    widget = StaticConstructObject(class("UserWidget"), owner)
    widget.WidgetTree = StaticConstructObject(class("WidgetTree"), widget)
    local canvas = StaticConstructObject(class("CanvasPanel"), widget.WidgetTree)
    widget.WidgetTree.RootWidget = canvas
    textBlock = StaticConstructObject(class("TextBlock"), canvas)
    local slot = canvas:AddChildToCanvas(textBlock)
    slot:SetAnchors({ Minimum = { X = 0.5, Y = 0.8 }, Maximum = { X = 0.5, Y = 0.8 } })
    slot:SetAlignment({ X = 0.5, Y = 0.5 })
    slot:SetAutoSize(true)
    widget:AddToViewport(9998)
    return true
end

local HIDDEN, SHOWN = 1, 3 -- Collapsed, HitTestInvisible
local shownUntil, current = 0, nil

local function show(answer)
    if not ensureWidget() then return end
    if answer then textBlock:SetText(FText(TEXT[answer])) end
    widget:SetVisibility(answer and SHOWN or HIDDEN)
    current = answer
end

local function guarded(fn)
    return function()
        local ok, err = pcall(fn)
        if not ok then log("error: " .. tostring(err)) end
    end
end

local ask = guarded(function()
    local answer = sense()
    if not answer then return end
    log("asked: " .. answer)
    show(answer)
    shownUntil = os.clock() + cfg.seconds
end)

local refresh = guarded(function()
    if os.clock() < shownUntil then return end
    local answer = nil
    if cfg.always_on then
        answer = sense()
        if answer == "none" then answer = nil end
    end
    if answer ~= current then
        show(answer)
        if cfg.always_on then log("hint: " .. (answer or "none")) end
    end
end)

RegisterKeyBind(Key[cfg.key], function() ExecuteInGameThread(ask) end)
-- Never LoopAsync: it runs Lua on a second thread that shares memory with the game thread, and that crashed the game.
LoopInGameThreadWithDelay(500, refresh)
log("loaded, key " .. cfg.key)
