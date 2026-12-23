-- SecretSense settings. Changes apply the next time the game starts.
return {
    key = "H",           -- cycles the panel: small -> detailed -> hidden
    start = "small",     -- how the panel starts: "small", "detailed" or "hidden"

    around_m = 40,       -- how far "around you" reaches, in metres
    near_m = 15,         -- two diamonds within this distance
    close_m = 5,         -- three diamonds within this distance
    floor_m = 12,        -- finds further above or below than this are on another floor and left out
    level_m = 4,         -- say "above" / "below" beyond this height difference
    rows = 5,            -- most lines shown under "Around you"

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
