-- Drawing helpers for the compass, the verdict and the legend. Sizes are in 1920x1080 units.
local UEHelpers = require("UEHelpers")
local U = {}

U.STYLE = "/Game/UI/UI_Style/"
U.WHITE = { R = 0.85, G = 0.85, B = 0.82, A = 1 }
U.DIM   = { R = 0.55, G = 0.56, B = 0.60, A = 1 }
U.GOLD  = { R = 1, G = 0.68, B = 0.24, A = 1 }
U.GREEN = { R = 0.35, G = 0.85, B = 0.40, A = 1 }
U.BACK  = { R = 0.012, G = 0.016, B = 0.045, A = 0.72 }
local COLLAPSED, SHOWN = 1, 3 -- SHOWN lets the mouse through

function U.class(name) return StaticFindObject("/Script/UMG." .. name) end

local assets = {}
function U.asset(path)
    local full = path:find("%.") and path or path .. "." .. path:match("[^/]+$")
    local o = assets[full]
    if o and o:IsValid() then return o end
    o = StaticFindObject(full)
    if not o:IsValid() then LoadAsset(full); o = StaticFindObject(full) end
    if not o:IsValid() then print("[SecretSense] missing artwork " .. full .. "\n"); return nil end
    assets[full] = o
    return o
end

function U.put(canvas, child, x, y, width, height, alignX)
    local slot = canvas:AddChildToCanvas(child)
    slot:SetAutoSize(width == nil)
    if width then slot:SetSize({ X = width, Y = height }) end
    slot:SetAlignment({ X = alignX or 0, Y = 0 })
    slot:SetPosition({ X = x, Y = y })
    child:SetVisibility(SHOWN)
    return { o = child, slot = slot, x = x }
end

local function color(widget, c) widget:SetColorAndOpacity({ SpecifiedColor = c, ColorUseRule = 0 }) end

local function label(parent, size, c)
    local t = StaticConstructObject(U.class("TextBlock"), parent)
    local font = t.Font
    font.FontObject = U.asset(U.STYLE .. "FontStyles/Rockwell")
    font.Size = size
    t.ShadowOffset.X, t.ShadowOffset.Y = 1.5, 1.5
    t.ShadowColorAndOpacity.A = 0.9
    color(t, c)
    return t
end

function U.text(canvas, x, y, size, c, alignX) return U.put(canvas, label(canvas, size, c), x, y, nil, nil, alignX) end

-- Texts below each other on a dark panel that is as large as they need. Long ones wrap at this width; they end at x.
-- lines: { size, color } each
local PAD = 10
function U.stack(canvas, x, y, width, lines)
    local panel, parts = StaticConstructObject(U.class("Border"), canvas), {}
    local stack = StaticConstructObject(U.class("VerticalBox"), panel)
    for i, l in ipairs(lines) do
        local t = label(stack, l[1], l[2])
        t.WrapTextAt, t.Justification = width, 2
        stack:AddChildToVerticalBox(t)
        t:SetVisibility(SHOWN)
        parts[i] = { o = t }
    end
    panel:SetBrushColor(U.BACK)
    panel:SetPadding({ Left = PAD, Top = PAD - 4, Right = PAD, Bottom = PAD - 4 })
    panel:SetContent(stack)
    stack:SetVisibility(SHOWN)
    U.put(canvas, panel, x + PAD, y, nil, nil, 1)
    return parts
end

-- art: a path in the game, or a texture object
function U.image(canvas, x, y, width, height, art, tint, nine)
    local i = StaticConstructObject(U.class("Image"), canvas)
    local b = i.Brush
    if art then b.ResourceObject = type(art) == "string" and U.asset(art) or art end
    if nine then
        b.DrawAs = 1 -- box: stretch the middle, keep the corners
        b.Margin.Left, b.Margin.Top, b.Margin.Right, b.Margin.Bottom = nine, nine, nine, nine
        b.ImageSize.X, b.ImageSize.Y = 64, 64
    end
    local part = U.put(canvas, i, x, y, width, height)
    if tint then i:SetColorAndOpacity(tint) end
    return part
end

-- A layer over the whole screen: the widget and its canvas, not in the viewport yet.
local layers = {} -- name -> { canvas, opacity, scale }
function U.layer(name)
    -- Not UEHelpers.GetGameInstance(): in the game world it can return a second instance with no viewport.
    local owner = UEHelpers.GetEngine().GameInstance
    if not owner:IsValid() then return nil end
    local root = StaticConstructObject(U.class("UserWidget"), owner)
    root.WidgetTree = StaticConstructObject(U.class("WidgetTree"), root)
    local canvas = StaticConstructObject(U.class("CanvasPanel"), root.WidgetTree)
    root.WidgetTree.RootWidget = canvas
    layers[name] = { canvas = canvas }
    return root, canvas
end

-- Gives the layers the opacity and zoom of the game's HUD, so they fade in and out as one with it.
function U.follow(opacity, scale)
    for _, l in pairs(layers) do
        if (l.opacity ~= opacity or l.scale ~= scale) and l.canvas:IsValid() then
            l.canvas:SetRenderOpacity(opacity)
            l.canvas:SetRenderScale({ X = scale, Y = scale })
            l.opacity, l.scale = opacity, scale
        end
    end
end

-- A box that hangs from the top right corner. Returns the canvas to draw on and its slot.
function U.corner(canvas)
    local box = StaticConstructObject(U.class("CanvasPanel"), canvas)
    local slot = canvas:AddChildToCanvas(box)
    slot:SetAnchors({ Minimum = { X = 1, Y = 0 }, Maximum = { X = 1, Y = 0 } })
    slot:SetAlignment({ X = 1, Y = 0 })
    box:SetRenderTransformPivot({ X = 1, Y = 0 })
    return box, slot
end

function U.frame(box, width, height)
    return U.image(box, 8, 8, width - 16, height - 16, nil, U.BACK),
           U.image(box, 0, 0, width, height, U.STYLE .. "GoldBoxChisel", { R = 1, G = 1, B = 1, A = 0.85 }, 0.4)
end

function U.spacer(box, x, y, width)
    return U.image(box, x, y, width, 12, U.STYLE .. "GoldSpacerChisel", { R = 1, G = 1, B = 1, A = 0.7 }, 0.5)
end

function U.show(part, on) part.o:SetVisibility(on and SHOWN or COLLAPSED) end
function U.visible(widget, on) widget:SetVisibility(on and SHOWN or COLLAPSED) end
function U.move(part, y, x) part.slot:SetPosition({ X = x or part.x, Y = y }) end
function U.write(part, s, c)
    part.o:SetText(FText(s))
    if c then color(part.o, c) end
end

local lib
function U.viewport()
    lib = lib or StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    return lib:GetViewportSize(UEHelpers.GetPlayerController())
end

-- What one 1920x1080 unit is in widget units, so everything fits every resolution.
function U.scale()
    local size = U.viewport()
    local dpi = lib:GetViewportScale(UEHelpers.GetPlayerController())
    if size.Y < 1 or dpi <= 0 then return nil end
    return math.min(size.X / 1920, size.Y / 1080) / dpi
end

return U
