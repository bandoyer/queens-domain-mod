# Queen's Domain mods

## SecretSense

A small panel that answers two questions while you play: is anything near me, and is anything left here? It never shows directions, names or exact places. It is read-only.

![Small and detailed panel](docs/panel.png)

- Top: the area, how much of it is found, and how many finds are left. "Area cleared" means nothing is left; "Cleared for now" means only finds tagged for later remain.
- Below the line: what is around you (40 m), nearest first. One diamond is around, two is within 15 m, three is within 5 m. "above" or "below" means more than 4 m of height difference.
- `H` switches between small, detailed (counts by type) and hidden.
- The panel hides with the game's own HUD: in menus, cutscenes and photo mode.

Settings, including which types to look for, are in `mods/SecretSense/Scripts/config.lua`.

### How it counts

- `data.lua` lists all 1,751 one-time finds in the game with their save IDs. The running save lists the IDs that are done, so the counts are exact and change the moment you pick something up.
- A closed chest, or a crate with something in it, counts as one. Once open, anything you leave inside counts.
- "For later" is the game's own tag for finds that are meant to be reached later. They are kept out of "left".
- An area is one of the game's map sections. Outdoors the terrain is shared, so the nearest find decides which section you are in.

### What it leaves out

- Enemy drops, shop stock, notes, empty crates, and secret walls the game does not count (ordinary gates and puzzle doors).
- 100 shimmer coins that belong to a quest fountain.
- Distance ignores walls, so something near may be in the next room. Finds more than 12 m above or below are not "around you".
- "Left" includes finds that need a key, a puzzle or a fight first, unless the game tags them for later.

### Changing it

- `finds.lua` counts, `panel.lua` draws, `main.lua` reads the game. Run `lua tests/finds_test.lua` after a change.
- After a game update, run `python3 -I tools/build_data.py` to rebuild `data.lua`.
- `tools/extractor/` is copied from [queens-domain-completionist](https://github.com/Kulizon/queens-domain-completionist) (MIT). It is only used to build the data, and is not part of the mod.
- `tools/dev/` drives the test copy: `redeploy.sh out.png` starts it with this repo's mod, `con.sh file.lua` runs Lua in the live game, `snap.sh out.png` takes the game's own screenshot, and `audit.lua` compares the data with the live world.

### Tested

In the test copy on 2026-12-22, with a copy of the real save:

- All finds in the loaded sections existed in the live world at the listed place. Collected pickups were gone.
- Picking up an item, opening a chest, breaking a crate and taking the contents each changed the counts correctly.
- Collecting the last two finds of a section showed "Area cleared".
- The panel hid in the pause menu, came back afterwards, and was sharp at 900p and 4K.
- One update takes under 1 ms, twice a second.
- Over eight minutes of moving every 1.5 seconds without a crash, then five more on the final version. Quitting to the title and loading again also worked.

Not tested: sections later in the game while playing them, and doors opened by switches (only in `tests/`).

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
