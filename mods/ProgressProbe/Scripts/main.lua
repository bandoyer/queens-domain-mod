-- ProgressProbe: read-only UE4SS test mod for Queen's Domain.
-- Shows one saved progress value on screen. It never changes game state or save files.
local UEHelpers = require("UEHelpers")

local TAG = "[ProgressProbe] "
local KEY = "TotalChestsOpened"
local LABEL = "Chests opened: "

local function log(s) print(TAG .. tostring(s) .. "\n") end

local lastShown, widget, textBlock

local function readValue()
    for _, save in ipairs(FindAllOf("FS_SaveSlot_C") or {}) do
        if save:IsValid() and not save:GetFullName():find("Default__", 1, true) then
            local found
            save.NamedSaveData:ForEach(function(k, v)
                if k:get():ToString() == KEY then found = v:get() end
            end)
            if found then return found end
        end
    end
end

local function class(name) return StaticFindObject("/Script/UMG." .. name) end

-- A level change drops the widget, so rebuild it whenever it is gone.
local function ensureWidget()
    if widget and widget:IsValid() and widget:IsInViewport() then return end
    -- Not UEHelpers.GetGameInstance(): in the game world it can return a second instance with no viewport.
    local owner = UEHelpers.GetEngine().GameInstance
    if not owner:IsValid() then return end
    widget = StaticConstructObject(class("UserWidget"), owner)
    widget.WidgetTree = StaticConstructObject(class("WidgetTree"), widget)
    local canvas = StaticConstructObject(class("CanvasPanel"), widget.WidgetTree)
    widget.WidgetTree.RootWidget = canvas
    textBlock = StaticConstructObject(class("TextBlock"), canvas)
    local slot = canvas:AddChildToCanvas(textBlock)
    slot:SetPosition({ X = 40, Y = 150 }) -- below the health bar
    slot:SetAutoSize(true)
    widget:SetVisibility(3) -- HitTestInvisible: never takes clicks
    widget:AddToViewport(9999)
    lastShown = nil
    log("widget created")
end

local function tick()
    local ok, err = pcall(function()
        local value = readValue()
        ensureWidget()
        local shown = LABEL .. (value and tostring(value) or "no save loaded")
        if shown ~= lastShown and textBlock and textBlock:IsValid() then
            textBlock:SetText(FText(shown))
            lastShown = shown
            log(shown)
        end
    end)
    if not ok then log("error: " .. tostring(err)) end
end

log("loaded")
LoopAsync(2000, function()
    ExecuteInGameThread(tick)
    return false
end)
