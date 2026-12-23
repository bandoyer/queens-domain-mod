-- SecretSense settings. Restart the game after changing them.
return {
    key = "H",            -- press to ask "is anything hidden near me?"
    always_on = true,     -- show hints by themselves while a secret is near; false: only when you press the key
    near_m = 15,          -- "nearby" range in metres
    close_m = 5,          -- "very close" range in metres
    height_m = 4,         -- ignore secrets this far above or below you
    seconds = 3,          -- how long an answer stays on screen
}
