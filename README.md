# Queen's Domain mods

## SecretSense

Shows "Something is hidden nearby" (15 m) or "Something is hidden very close" (5 m) by itself while an unopened secret door is near, and nothing otherwise. Press `H` to ask directly, which also answers "Nothing hidden close by". It never says which wall, which direction, or what is behind it. It is read-only.

Settings are in `mods/SecretSense/Scripts/config.lua`, including `always_on = false` to show hints only when `H` is pressed.

- It covers `SecretWall` doors that count toward the game's secret-door total. Other hidden things (items, uncounted passages) are not covered, so "nothing" is not a guarantee.
- Distance ignores walls, so a secret may be in the next room. Doors more than 4 m above or below are ignored.
- It does not say whether a door opens from your side. `CanOpenFromPlayerPos` gave inconsistent results at a distance, so that was left out.

Tested in the throwaway copy on 2026-12-22: close at 4 m, nearby at 12 m, quiet at 25 m and beside an opened door; text shown in the world; over six minutes in the world without a crash. Not confirmed: every `H` press registering (the hidden test window drops keys) and the answer disappearing after three seconds.

### UE4SS notes

- Never use `LoopAsync` (deprecated). It runs Lua on a second thread without the game-thread lock while sharing the same Lua memory. This crashed Dan's game on 2026-12-22 after 23 minutes. Under stress in the test copy it crashed within 20 seconds; `LoopInGameThreadWithDelay` did 106,000 runs in 221 seconds without a crash.
- Use `UEHelpers.GetEngine().GameInstance` as the widget owner. `UEHelpers.GetGameInstance()` can return an instance with no viewport in the game world.

## Tested with

Queen's Domain 1.01.08a (Unreal Engine 4.27), Proton Experimental, UE4SS v4.0.0.

## Install

1. Extract `UE4SS_v4.0.0.zip` from https://github.com/UE4SS-RE/RE-UE4SS/releases into `QueensDomain/QueensDomain/Binaries/Win64/`.
2. In `ue4ss/Mods/mods.txt`, set the bundled mods to `0`.
3. Copy the folders in `mods/` into `ue4ss/Mods/`.
4. Set the Steam launch option: `WINEDLLOVERRIDES="dwmapi=n,b" %command%`

To uninstall, delete `dwmapi.dll` and the `ue4ss` folder, then clear the launch option.

The log is `ue4ss/UE4SS.log`; look for `[SecretSense]`.

## Test copy

`tools/run-test-copy.sh` runs a separate copy of the game and Proton prefix in `~/.cache/queens-domain-test`, so real saves and Steam Cloud are not involved.
