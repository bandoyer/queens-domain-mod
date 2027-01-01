-- The marker on the rim of the game's own compass, the verdict under it, and below that the clue or the legend.
-- Sizes are in 1920x1080 units.
local U = require("ui")
local C = {}

local ART = debug.getinfo(1, "S").source:match("^@(.*)[/\\]") .. "/../art/"
local MENU, CHARM = "/Game/UI/Menus/GameMenuIcons/", "/Game/Items/Accessories/RuneVisionAccessory/"
local rows = { "door", "upgrade", "gear", "relic", "chest", "key", "orb", "supply", "coin" }
local KINDS = {
    door    = { "Secret doors",   CHARM .. "RuneVisionCharm_Icon" },
    upgrade = { "Upgrades",       MENU .. "UpgradesCategoryIcon" },
    gear    = { "Gear",           MENU .. "WeaponCategoryIcon" },
    relic   = { "Treasures",      MENU .. "TreasureCategoryIcon" },
    chest   = { "Chests",         CHARM .. "Charms/Runecharm_Chest_Item_Icon" },
    key     = { "Key items",      MENU .. "KeyCategoryIcon" },
    orb     = { "Weapon XP orbs", "/Game/Items/Consumables/WeaponXPOrb/WeaponXPPotion_Icon" },
    supply  = { "Consumables",    MENU .. "ConsumableCategoryIcon" },
    coin    = { "Coins",          "/Game/Items/Treasure/Coins/Coin_Icon" },
}
C.rows = rows
local OFTEN = 6 -- the rows after this one are the small stuff, below a line
-- The game's compass is 144 wide, 30 from the top right corner. The marks are drawn over it, 210 wide.
local DIAL, CENTER_X, CENTER_Y = 210, 102, 102
local W, PAD, ROW, TOP = 370, 24, 40, 80

local root, dial, dialSlot, note, noteSlot, hint, hintSlot, box, boxSlot, w
C.shown = {}

-- "b98aff" -> the linear color the widgets want
local function tint(hex, a)
    local function part(i)
        local v = tonumber(hex:sub(i, i + 1), 16) / 255
        return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
    end
    return { R = part(1), G = part(3), B = part(5), A = a or 1 }
end

local function art(name)
    local t = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary"):ImportFileAsTexture2D(root, ART .. name .. ".png")
    if not t:IsValid() then print("[SecretSense] missing artwork " .. ART .. name .. ".png\n"); return nil end
    return t
end

local function rowTop(i) return TOP + (i - 1) * ROW + (i > OFTEN and 14 or 0) end

local function build(cfg)
    local canvas
    root, canvas = U.layer("compass")
    if not root then return false end
    dial, dialSlot = U.corner(canvas)
    dialSlot:SetSize({ X = DIAL, Y = DIAL })
    local marker = art("marker")
    w = { rows = {} }
    w.ring = U.image(dial, 0, 0, DIAL, DIAL, art("ring"))
    w.marker = U.image(dial, 0, 0, DIAL, DIAL, marker)
    w.tick = U.image(dial, 6, 164, 28, 28, art("tick"))

    note, noteSlot = U.corner(canvas)
    noteSlot:SetSize({ X = W, Y = 60 })
    w.verdict = U.text(note, W, 0, 17, U.WHITE, 1)
    w.more = U.text(note, W, 27, 14, U.DIM, 1)

    hint, hintSlot = U.corner(canvas)
    hintSlot:SetSize({ X = W, Y = 200 })
    w.clue = U.stack(hint, W, 0, W - 10, { { 15, U.WHITE }, { 12, U.DIM } })

    local h = rowTop(#rows) + ROW + 40
    box, boxSlot = U.corner(canvas)
    boxSlot:SetSize({ X = W, Y = h })
    U.frame(box, W, h)
    w.name = U.text(box, PAD, 19, 20, U.GOLD)
    w.part = U.text(box, W - PAD, 24, 14, U.DIM, 1)
    U.spacer(box, PAD - 6, 56, W - 2 * PAD + 12)
    w.bar = U.image(box, 14, TOP, W - 28, ROW - 2, nil, { R = 0.07, G = 0.19, B = 0.06, A = 0.85 })
    U.image(box, PAD, rowTop(OFTEN + 1) - 9, W - 2 * PAD, 2, nil, { R = 0.25, G = 0.20, B = 0.05, A = 0.7 })
    for i, kind in ipairs(rows) do
        local k, y = KINDS[kind], rowTop(i)
        local r = { mark = U.image(box, -48, y - 1, 168, 168, marker, tint(cfg.colors[kind])), icon = U.image(box, 58, y + 5, 28, 28, k[2]),
                    label = U.text(box, 100, y + 5, 17, U.WHITE),
                    count = U.text(box, W - PAD - 46, y + 5, 17, U.WHITE, 1), state = U.text(box, W - PAD, y + 7, 15, U.GOLD, 1) }
        U.write(r.label, k[1])
        w.rows[i] = r
    end
    U.write(U.text(box, W / 2, h - 40, 13, U.DIM, 0.5), "Arrows and Enter, " .. cfg.legend_key .. " to close")
    U.visible(dial, false); U.visible(note, false); U.visible(hint, false); U.visible(box, false)
    root:AddToViewport(6)
    return true
end

local size -- of the screen when the layer was last fitted to it
local function ready(cfg)
    if not (root and root:IsValid() and root:IsInViewport()) then
        if not build(cfg) then return false end
        size, C.shown = nil, {}
    end
    local now = U.viewport()
    if not size or now.X ~= size.X or now.Y ~= size.Y then
        local k = U.scale()
        if not k then return false end
        dialSlot:SetPosition({ X = (DIAL / 2 - CENTER_X) * k, Y = (CENTER_Y - DIAL / 2) * k })
        noteSlot:SetPosition({ X = -cfg.right * k, Y = cfg.top * k })
        hintSlot:SetPosition({ X = -cfg.right * k, Y = cfg.legend_top * k })
        boxSlot:SetPosition({ X = -cfg.right * k, Y = cfg.legend_top * k })
        for _, part in ipairs({ dial, note, hint, box }) do part:SetRenderScale({ X = k, Y = k }) end
        size = { X = now.X, Y = now.Y }
    end
    return true
end

-- mark: { kind, glow, level } or nil for a bare compass.
function C.mark(mark, cfg)
    if not mark and not (root and root:IsValid()) then return end
    if not ready(cfg) then return end
    local sig = mark and mark.kind .. tostring(mark.glow) .. tostring(mark.level) or ""
    if sig == C.shown.mark then return end
    C.shown.mark = sig
    U.visible(dial, mark ~= nil)
    if not mark then return end
    local c = tint(cfg.colors[mark.kind])
    U.show(w.ring, mark.glow); U.show(w.marker, not mark.glow); U.show(w.tick, mark.level ~= nil)
    for _, part in ipairs({ w.ring, w.marker, w.tick }) do part.o:SetColorAndOpacity(c) end
    if mark.level then w.tick.o:SetRenderTransformAngle(mark.level == "above" and 0 or 180) end
end

-- 0 to 1: how bright the glow is
function C.bright(b) w.ring.o:SetRenderOpacity(b) end

-- degrees: 0 is ahead, 90 is to the right
function C.turn(degrees) w.marker.o:SetRenderTransformAngle(degrees) end

-- The verdict under the compass: a line, a smaller one, and whether it is time to move on. nil hides it.
function C.verdict(line, more, done, cfg)
    if not line and not (root and root:IsValid()) then return end
    if not ready(cfg) then return end
    local sig = line and line .. "|" .. more or ""
    if sig == C.shown.verdict then return end
    C.shown.verdict = sig
    U.visible(note, line ~= nil)
    if not line then return end
    U.write(w.verdict, line, done and U.GREEN or U.WHITE); U.write(w.more, more)
end

-- The clue, and the small line below it that says what the key does next. nil hides it.
function C.clue(text, next, cfg)
    if not text and not (root and root:IsValid()) then return end
    if not ready(cfg) then return end
    local sig = text and text .. "|" .. next or ""
    if sig == C.shown.clue then return end
    C.shown.clue = sig
    U.visible(hint, text ~= nil)
    if text then U.write(w.clue[1], text); U.write(w.clue[2], next) end
end

-- area: { name, part, rows = how many are left per row }, or nil to close the legend
function C.legend(area, picked, on, cfg)
    if not area and not (root and root:IsValid()) then return end
    if not ready(cfg) then return end
    local sig = area and { area.name, area.part, picked } or {}
    if area then for _, kind in ipairs(rows) do sig[#sig + 1] = tostring(on[kind]) .. (area.rows[kind] or 0) end end
    sig = table.concat(sig, " ")
    if sig == C.shown.legend then return end
    C.shown.legend = sig
    U.visible(box, area ~= nil)
    if not area then return end
    U.write(w.name, area.name); U.write(w.part, area.part)
    U.move(w.bar, rowTop(picked))
    for i, r in ipairs(w.rows) do
        local yes, n = on[rows[i]], area.rows[rows[i]]
        U.write(r.count, n and tostring(n) or "-")
        U.write(r.state, yes and "On" or "Off", yes and U.GOLD or U.DIM)
        for _, part in ipairs({ r.mark, r.icon, r.label, r.count }) do part.o:SetRenderOpacity(yes and 1 or 0.45) end
    end
end

return C
