-- SecretSense settings. Changes apply the next time the game starts.
return {
    key = "H",           -- shows or hides everything
    shown = true,        -- whether everything is shown when the game starts

    -- The compass marker
    legend_key = "L",    -- opens and closes the legend: what is left by type; arrow keys and Enter turn types on and off
    skip_key = "N",      -- points at the next find instead
    clue_key = "C",      -- shows or hides a clue about that find; false switches clues off
    more_key = "V",      -- a stronger clue, and after the last one the first again
    reach_m = 100,       -- how far the compass reaches, inside the area you are in
    glow_m = 10,         -- closer than this the marker becomes a glow, unless a wall is in between
    glow_from = 0.3,     -- how bright the glow starts; it is at its brightest within 2 metres
    detour_m = 8,        -- how much longer than the straight line the way to a find may be to count as the same space
    level_m = 4,         -- the small tick for "above" or "below" shows beyond this height difference
    colors = {
        door = "b98aff", upgrade = "5cc8ff", gear = "ff7a4d", relic = "ffd884", chest = "ffd884", key = "f5f6f2",
        orb = "74dd7c", supply = "74dd7c", coin = "74dd7c",
    },
    -- What the compass starts with. After that the legend's choices count; they are kept in choices.txt.
    compass = { door = true, upgrade = true, gear = true, relic = true, chest = true, key = true,
                orb = false, supply = false, coin = false },

    -- What to look for. Set a type to false to ignore it everywhere, also in the Travel mod.
    types = {
        door = true,     -- secret doors
        chest = true,
        key = true,      -- key items
        gear = true,     -- weapons, throwing weapons, accessories
        upgrade = true,  -- meals, crystal fragments and other upgrades
        relic = true,    -- skulls, eggs, treasures, star lizards
        supply = true,   -- potions, herbs, cures and orbs lying around
        crate = true,    -- breakable crates and barrels with something in them
        coin = true,
    },

    right = 30,              -- place of the verdict and the legend, from the right edge (1920x1080 units)
    top = 192,               -- the verdict, from the top
    legend_top = 252,        -- the legend or the clue, from the top
}
