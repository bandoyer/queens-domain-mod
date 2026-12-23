-- The panel on the right of the screen, made of the game's own frame, font and icons.
-- Sizes are in 1920x1080 units; one scale on the panel makes them fit any resolution.
local UEHelpers = require("UEHelpers")
local P = {}

local STYLE = "/Game/UI/UI_Style/"
local MENU = "/Game/UI/Menus/GameMenuIcons/"
local CHARM = "/Game/Items/Accessories/RuneVisionAccessory/"
local KINDS = {
    door    = { "Secret door",  "Secret doors",  CHARM .. "RuneVisionCharm_Icon" },
    chest   = { "Chest",        "Chests",        CHARM .. "Charms/Runecharm_Chest_Item_Icon" },
    key     = { "Key item",     "Key items",     MENU .. "KeyCategoryIcon" },
    gear    = { "Gear",         "Gear",          MENU .. "WeaponCategoryIcon" },
    upgrade = { "Upgrade",      "Upgrades",      MENU .. "UpgradesCategoryIcon" },
    relic   = { "Treasure",     "Treasures",     MENU .. "TreasureCategoryIcon" },
    supply  = { "Consumable",   "Consumables",   MENU .. "ConsumableCategoryIcon" },
    crate   = { "Breakable",    "Breakables",    MENU .. "AllItemsCategoryIcon" },
    coin    = { "Coins",        "Coins",         "/Game/Items/Treasure/Coins/Coin_Icon" },
}
local ORDER = { "door", "chest", "key", "gear", "upgrade", "relic", "supply", "crate", "coin" }
local PIPS = { close = 3, near = 2, around = 1 } -- lit diamonds per row

local W, PAD, ROW = 370, 24, 36
local WHITE = { R = 0.85, G = 0.85, B = 0.82, A = 1 }
local DIM   = { R = 0.55, G = 0.56, B = 0.60, A = 1 }
local GOLD  = { R = 1, G = 0.68, B = 0.24, A = 1 }
local GREEN = { R = 0.35, G = 0.85, B = 0.40, A = 1 }
local UNLIT = { R = 0.16, G = 0.17, B = 0.24, A = 1 }
local COLLAPSED, SHOWN = 1, 3 -- SHOWN lets the mouse through

local function class(name) return StaticFindObject("/Script/UMG." .. name) end

local assets = {}
local function asset(path)
    local full = path:find("%.") and path or path .. "." .. path:match("[^/]+$")
    local o = assets[full]
    if o and o:IsValid() then return o end
    o = StaticFindObject(full)
    if not o:IsValid() then LoadAsset(full); o = StaticFindObject(full) end
    if not o:IsValid() then print("[SecretSense] missing artwork " .. full .. "\n"); return nil end
    assets[full] = o
    return o
end

local root, panel, panelSlot, w -- w: the panel's parts by name

local function put(canvas, child, x, y, width, height, alignX)
    local slot = canvas:AddChildToCanvas(child)
    slot:SetAutoSize(width == nil)
    if width then slot:SetSize({ X = width, Y = height }) end
    slot:SetAlignment({ X = alignX or 0, Y = 0 })
    slot:SetPosition({ X = x, Y = y })
    child:SetVisibility(SHOWN)
    return { o = child, slot = slot, x = x }
end

local function color(widget, c) widget:SetColorAndOpacity({ SpecifiedColor = c, ColorUseRule = 0 }) end

local function text(canvas, x, y, size, c, alignX)
    local t = StaticConstructObject(class("TextBlock"), canvas)
    local font = t.Font
    font.FontObject = asset(STYLE .. "FontStyles/Rockwell")
    font.Size = size
    t.ShadowOffset.X, t.ShadowOffset.Y = 1.5, 1.5
    t.ShadowColorAndOpacity.A = 0.9
    color(t, c)
    return put(canvas, t, x, y, nil, nil, alignX)
end

local function image(canvas, x, y, width, height, path, tint, nine)
    local i = StaticConstructObject(class("Image"), canvas)
    local b = i.Brush
    if path then b.ResourceObject = asset(path) end
    if nine then
        b.DrawAs = 1 -- box: stretch the middle, keep the corners
        b.Margin.Left, b.Margin.Top, b.Margin.Right, b.Margin.Bottom = nine, nine, nine, nine
        b.ImageSize.X, b.ImageSize.Y = 64, 64
    end
    local part = put(canvas, i, x, y, width, height)
    if tint then i:SetColorAndOpacity(tint) end
    return part
end

local function build(rows)
    -- Not UEHelpers.GetGameInstance(): in the game world it can return a second instance with no viewport.
    local owner = UEHelpers.GetEngine().GameInstance
    if not owner:IsValid() then return false end
    root = StaticConstructObject(class("UserWidget"), owner)
    root.WidgetTree = StaticConstructObject(class("WidgetTree"), root)
    local canvas = StaticConstructObject(class("CanvasPanel"), root.WidgetTree)
    root.WidgetTree.RootWidget = canvas

    panel = StaticConstructObject(class("CanvasPanel"), canvas)
    panelSlot = canvas:AddChildToCanvas(panel)
    panelSlot:SetAnchors({ Minimum = { X = 1, Y = 0 }, Maximum = { X = 1, Y = 0 } })
    panelSlot:SetAlignment({ X = 1, Y = 0 })
    panel:SetRenderTransformPivot({ X = 1, Y = 0 })

    w = { rows = {}, cells = {} }
    w.back = image(panel, 8, 8, W - 16, 100, nil, { R = 0.012, G = 0.016, B = 0.045, A = 0.72 })
    w.frame = image(panel, 0, 0, W, 116, STYLE .. "GoldBoxChisel", { R = 1, G = 1, B = 1, A = 0.85 }, 0.4)
    w.name = text(panel, PAD, 19, 20, GOLD)
    w.part = text(panel, W - PAD, 24, 14, DIM, 1)
    w.track = image(panel, PAD, 55, W - 2 * PAD, 5, nil, { R = 0.10, G = 0.10, B = 0.13, A = 1 })
    w.fill = image(panel, PAD, 55, 1, 5, nil, GOLD)
    w.left = text(panel, PAD, 68, 17, WHITE)
    w.later = text(panel, W - PAD, 71, 14, DIM, 1)
    for i, kind in ipairs(ORDER) do
        w.cells[i] = { kind = kind, icon = image(panel, 0, 0, 26, 26, KINDS[kind][3]), n = text(panel, 0, 0, 16, WHITE) }
    end
    w.line = image(panel, PAD - 6, 0, W - 2 * PAD + 12, 12, STYLE .. "GoldSpacerChisel", { R = 1, G = 1, B = 1, A = 0.7 }, 0.5)
    for i = 1, rows do
        local r = { icon = image(panel, PAD, 0, 28, 28, KINDS.chest[3]), label = text(panel, PAD + 38, 0, 17, WHITE),
                    level = text(panel, W - PAD - 62, 0, 14, DIM, 1), pips = {} }
        for n = 1, 3 do
            r.pips[n] = image(panel, W - PAD - 50 + (n - 1) * 19, 0, 10, 10)
            r.pips[n].o:SetRenderTransformAngle(45)
        end
        w.rows[i] = r
    end
    w.foot = text(panel, PAD, 0, 15, DIM)

    w.toast = text(canvas, 0, 0, 30, GOLD, 0.5)
    w.toast.slot:SetAnchors({ Minimum = { X = 0.5, Y = 0.22 }, Maximum = { X = 0.5, Y = 0.22 } })
    w.toast.o:SetVisibility(COLLAPSED)
    root:AddToViewport(5)
    return true
end

local function show(part, on) part.o:SetVisibility(on and SHOWN or COLLAPSED) end
local function move(part, y, x) part.slot:SetPosition({ X = x or part.x, Y = y }) end
local function write(part, s, c)
    part.o:SetText(FText(s))
    if c then color(part.o, c) end
end

-- Keeps 1920x1080 units on every resolution.
local function place(cfg)
    local lib = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    local pc = UEHelpers.GetPlayerController()
    local size, dpi = lib:GetViewportSize(pc), lib:GetViewportScale(pc)
    if size.Y < 1 or dpi <= 0 then return end
    local k = math.min(size.X / 1920, size.Y / 1080) / dpi
    panelSlot:SetPosition({ X = -cfg.right * k, Y = cfg.top * k })
    panel:SetRenderScale({ X = k, Y = k })
    w.toast.o:SetRenderScale({ X = k, Y = k })
end

local last
-- v: { name, part, found, left, later, kinds, rows, laterNear, toast } or nil to hide everything
function P.draw(v, mode, cfg)
    if not (root and root:IsValid() and root:IsInViewport()) then
        if not v then return end
        if not build(cfg.rows) then return end
        last = nil
    end
    if not v then
        if last ~= "off" then root:SetVisibility(COLLAPSED); last = "off" end
        return
    end
    -- only touch the widgets when something to show has changed
    local size = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary"):GetViewportSize(UEHelpers.GetPlayerController())
    local sig = { mode, size.X, size.Y, v.name, v.part, v.found, v.left, v.later, v.laterNear, tostring(v.toast) }
    for _, r in ipairs(v.rows) do sig[#sig + 1] = r.kind .. r.n .. r.range .. (r.level or "") end
    sig = table.concat(sig, "|")
    if sig == last then return end
    last = sig
    root:SetVisibility(SHOWN)
    place(cfg)

    show(w.toast, v.toast ~= nil)
    if v.toast then write(w.toast, v.toast) end
    panel:SetVisibility(mode == "hidden" and COLLAPSED or SHOWN)
    if mode == "hidden" then return end

    local cleared = v.left == 0
    write(w.name, v.name); write(w.part, v.part)
    local share = v.found + v.left + v.later > 0 and v.found / (v.found + v.left + v.later) or 1
    w.fill.slot:SetSize({ X = math.max(1, (W - 2 * PAD) * share), Y = 5 })
    w.fill.o:SetColorAndOpacity(cleared and GREEN or GOLD)
    write(w.left, cleared and (v.later > 0 and "Cleared for now" or "Area cleared") or v.left .. " left in this area", cleared and GREEN or WHITE)
    show(w.later, v.later > 0)
    if v.later > 0 then write(w.later, "+" .. v.later .. " for later") end

    local y, n = 100, 0
    for _, c in ipairs(w.cells) do
        local count = mode == "detailed" and v.kinds[c.kind] or 0
        show(c.icon, count > 0); show(c.n, count > 0)
        if count > 0 then
            local x = PAD + (n % 4) * 80
            local cy = y + math.floor(n / 4) * 34
            move(c.icon, cy, x); move(c.n, cy + 1, x + 32); write(c.n, tostring(count))
            n = n + 1
        end
    end
    y = y + math.ceil(n / 4) * 34
    move(w.line, y); y = y + 18
    for i, row in ipairs(w.rows) do
        local r = v.rows[i]
        show(row.icon, r ~= nil); show(row.label, r ~= nil); show(row.level, r ~= nil and r.level ~= nil)
        for _, pip in ipairs(row.pips) do show(pip, r ~= nil) end
        if r then
            local k = KINDS[r.kind]
            row.icon.o:SetBrushFromTexture(asset(k[3]), false)
            move(row.icon, y); move(row.label, y + 1); move(row.level, y + 4)
            write(row.label, r.n > 1 and k[2] .. "  x" .. r.n or k[1], r.range == "around" and DIM or WHITE)
            if r.level then write(row.level, r.level) end
            for n, pip in ipairs(row.pips) do
                move(pip, y + 9); pip.o:SetColorAndOpacity(n <= PIPS[r.range] and GOLD or UNLIT)
            end
            y = y + ROW
        end
    end
    local foot
    if #v.rows == 0 then foot = "Nothing left around you"
    elseif #v.rows > #w.rows then foot = "and more" end
    if v.laterNear > 0 then foot = (foot and foot .. ", " or "") .. v.laterNear .. " for later" end
    show(w.foot, foot ~= nil)
    if foot then move(w.foot, y + 2); write(w.foot, foot, #v.rows == 0 and v.laterNear == 0 and GREEN or DIM); y = y + 28 end

    local h = y + 20
    w.frame.slot:SetSize({ X = W, Y = h }); w.back.slot:SetSize({ X = W - 16, Y = h - 16 })
    panelSlot:SetSize({ X = W, Y = h })
end

return P
