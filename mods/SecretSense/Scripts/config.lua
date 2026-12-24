-- SecretSense settings. Changes apply the next time the game starts.
return {
    key = "H",           -- cycles what is shown: small panel -> detailed panel -> compass -> nothing
    start = "compass",   -- what to start with: "small", "detailed", "compass" or "hidden"

    around_m = 40,       -- how far "around you" reaches, in metres
    near_m = 15,         -- two diamonds within this distance
    close_m = 5,         -- three diamonds within this distance
    floor_m = 12,        -- finds further above or below than this are on another floor and left out
    level_m = 4,         -- say "above" / "below" beyond this height difference
    rows = 5,            -- most lines shown under "Around you"

    -- The compass marker
    legend_key = "L",    -- opens and closes the legend; arrow keys and Enter turn types on and off
    skip_key = "N",      -- points at the next find instead
    reach_m = 100,       -- how far the compass reaches, inside the area you are in
    glow_m = 10,         -- closer than this the marker becomes a glow, unless a wall is in between
    glow_from = 0.3,     -- how bright the glow starts; it is at its brightest within 2 metres
    detour_m = 8,        -- how much longer than the straight line the way to a find may be to count as the same space
    legend_seconds = 6,  -- how long the legend shows when H switches to the compass
    colors = {
        door = "b98aff", upgrade = "5cc8ff", gear = "ff7a4d", relic = "ffd884", chest = "ffd884", key = "f5f6f2",
        orb = "74dd7c", supply = "74dd7c", coin = "74dd7c",
    },
    -- What the compass starts with. After that the legend's choices count; they are kept in choices.txt.
    compass = { door = true, upgrade = true, gear = true, relic = true, chest = true, key = true,
                orb = false, supply = false, coin = false },

    -- What to look for. Set a type to false to ignore it everywhere, also for "cleared".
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

    right = 30, top = 190, -- place of the panel, from the top right corner (1920x1080 units)
    cleared_seconds = 6,   -- how long the "Area cleared" message stays
}
