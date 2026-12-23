-- The panel on the right of the screen, made of the game's own frame, font and icons.
-- Sizes are in 1920x1080 units; one scale on the panel makes them fit any resolution.
local U = require("ui")
local P = {}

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
P.KINDS = KINDS
local ORDER = { "door", "chest", "key", "gear", "upgrade", "relic", "supply", "crate", "coin" }
local PIPS = { close = 3, near = 2, around = 1 } -- lit diamonds per row

local W, PAD, ROW = 370, 24, 36
local WHITE, DIM, GOLD, GREEN = U.WHITE, U.DIM, U.GOLD, U.GREEN
local UNLIT = { R = 0.16, G = 0.17, B = 0.24, A = 1 }
local text, image, show, move, write = U.text, U.image, U.show, U.move, U.write

local root, panel, panelSlot, w -- w: the panel's parts by name

local function build(rows)
    local canvas
    root, canvas = U.layer("panel")
    if not root then return false end
    panel, panelSlot = U.corner(canvas)

    w = { rows = {}, cells = {} }
    w.back, w.frame = U.frame(panel, W, 116)
    w.name = text(panel, PAD, 19, 20, GOLD)
    w.part = text(panel, W - PAD, 24, 14, DIM, 1)
    w.track = image(panel, PAD, 55, W - 2 * PAD, 5, nil, { R = 0.10, G = 0.10, B = 0.13, A = 1 })
    w.fill = image(panel, PAD, 55, 1, 5, nil, GOLD)
    w.left = text(panel, PAD, 68, 17, WHITE)
    w.later = text(panel, W - PAD, 71, 14, DIM, 1)
    for i, kind in ipairs(ORDER) do
        w.cells[i] = { kind = kind, icon = image(panel, 0, 0, 26, 26, KINDS[kind][3]), n = text(panel, 0, 0, 16, WHITE) }
    end
    w.line = U.spacer(panel, PAD - 6, 0, W - 2 * PAD + 12)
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
    show(w.toast, false)
    root:AddToViewport(5)
    return true
end

local function place(cfg)
    local k = U.scale()
    if not k then return end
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
        if last ~= "off" then U.visible(root, false); last = "off" end
        return
    end
    -- only touch the widgets when something to show has changed
    local size = U.viewport()
    local sig = { mode, size.X, size.Y, v.name, v.part, v.found, v.left, v.later, v.laterNear, tostring(v.toast) }
    for _, r in ipairs(v.rows) do sig[#sig + 1] = r.kind .. r.n .. r.range .. (r.level or "") end
    sig = table.concat(sig, "|")
    if sig == last then return end
    last = sig
    U.visible(root, true)
    place(cfg)

    show(w.toast, v.toast ~= nil)
    if v.toast then write(w.toast, v.toast) end
    U.visible(panel, mode ~= "hidden")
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
            row.icon.o:SetBrushFromTexture(U.asset(k[3]), false)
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
