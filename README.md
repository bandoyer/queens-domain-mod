# Queen's Domain mods

A personal, unofficial mod for the PC version of Queen's Domain, made for keyboard and mouse and tested on Linux with Proton. It contains no game files. Spoiler warning: `data.lua` lists where every find is, without names.

## SecretSense

Helps you find what the game barely marks, in two ways: a small panel (is anything near me, is anything left here?) and a compass marker that points to the next worthwhile find. It never shows names, and it does not change anything in the game or the save.

It starts with the compass. `H` cycles compass, nothing, small panel, detailed panel. `start` in the config sets which one you begin with. Everything fades and zooms in together with the game's own HUD.

### Panel

![Small and detailed panel](docs/panel.png)

- Top: the area, how much of it is found, and how many finds are left. "Area cleared" means nothing is left; "Cleared for now" means only finds tagged for later remain.
- Below the line: what is around you (40 m), nearest first. One diamond is around, two is within 15 m, three is within 5 m. "above" or "below" means more than 4 m of height difference.
- The detailed panel adds counts by type.
- The panel gives no direction. Both the panel and the compass hide with the game's own HUD: in menus, cutscenes and photo mode.

### Compass

![Marker, glow and legend](docs/compass.png)

- One marker on the rim of the game's own compass points to the nearest find of the types that are on, up to 100 m away in the area you are in. The top of the rim is straight ahead. It points in a straight line, through walls.
- The color is the type. Within 10 m the marker becomes a glow, and the last bit is up to you. A small tick means more than 4 m above or below.
- No marker means nothing of those types is left within reach, apart from finds for later.
- `N` skips to the next find. Once all have been skipped, or in another area, it starts over.
- `L` opens the legend. Up, Down and Enter turn types on and off. The camera is held while it is open, because the game also turns it with the arrow keys. The choices are kept in `choices.txt` in the mod folder and only change the compass, not the panel or "Area cleared".
- A chest or crate counts when something in it is of a type that is on. For 20 chests the data does not say what is inside; the compass points to those too.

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

- `finds.lua` counts and picks the compass target, `panel.lua` and `compass.lua` draw with the help of `ui.lua`, `choices.lua` keeps the legend's choices, `main.lua` reads the game and the keys. Run `lua tests/finds_test.lua` after a change.
- `tools/make_art.sh` draws the marker, glow and tick in `mods/SecretSense/art/`.
- After a game update, run `python3 -I tools/build_data.py` to rebuild `data.lua`.
- `tools/extractor/` is copied from [queens-domain-completionist](https://github.com/Kulizon/queens-domain-completionist) (MIT). It is only used to build the data, and is not part of the mod.
- `tools/dev/` drives the test copy: `redeploy.sh out.png` starts it, without key presses, with this repo's mod, `con.sh file.lua` runs Lua in the live game, `snap.sh out.png` takes the game's own screenshot, `keys.sh h l` presses keys (only when the test window has focus), `twin.lua` loads a second copy of the mod whose keys can be called from the console (`K.H()`), and `audit.lua` compares the data with the live world.

### Tested

In the test copy on 2026-12-22, with a copy of the real save:

- All finds in the loaded sections existed in the live world at the listed place. Collected pickups were gone.
- Picking up an item, opening a chest, breaking a crate and taking the contents each changed the counts correctly.
- Collecting the last two finds of a section showed "Area cleared".
- The panel hid in the pause menu, came back afterwards, and was sharp at 900p and 4K.
- One update takes under 1 ms, twice a second.
- Over eight minutes of moving every 1.5 seconds without a crash, then five more on the final version. Quitting to the title and loading again also worked.

Compass, in the test copy on 2026-12-23:

- The marker matched the game's own look-at direction when facing a find and with the find 90 degrees to the right.
- Glow, height tick, skipping, all modes, the legend and saved choices (also after a restart) worked. The arrow keys moved only the legend while it was open and turned the camera again after it closed.
- Pausing or going to the title screen closed the legend and freed the camera. Loading the save again worked.
- Sharp at 900p and 4K. The marker costs about 0.13 ms per frame.
- 12 minutes with a jump every 1.5 seconds and 4 random key actions a second, without an error or crash.

Not tested: sections later in the game while playing them, and doors opened by switches (only in `tests/`).

### UE4SS notes

- `KismetRenderingLibrary:ImportFileAsTexture2D` loads a PNG from the mod folder, so the mod needs no packed assets.
- Send test keys with `tools/dev/keys.sh`. Keys from `omarchy agent computer key` can stay "down" for UE4SS, which then ignores the next press.

- Never use `LoopAsync` (deprecated). It runs Lua on a second thread without the game-thread lock while sharing the same Lua memory. This crashed the game on 2026-12-22 after 23 minutes. Under stress in the test copy it crashed within 20 seconds; `LoopInGameThreadWithDelay` did 106,000 runs in 221 seconds without a crash.
- Use `UEHelpers.GetEngine().GameInstance` as the widget owner. `UEHelpers.GetGameInstance()` can return an instance with no viewport in the game world.

## Tested with

Queen's Domain 1.01.08a (Unreal Engine 4.27), Proton Experimental, UE4SS v4.0.0.

## Install

1. Extract `UE4SS_v4.0.0.zip` from https://github.com/UE4SS-RE/RE-UE4SS/releases into `QueensDomain/QueensDomain/Binaries/Win64/`.
2. In `ue4ss/Mods/mods.txt`, set the bundled mods to `0`.
3. Copy the folders in `mods/` into `ue4ss/Mods/`. When updating, keep `SecretSense/choices.txt`.
4. Set the Steam launch option: `WINEDLLOVERRIDES="dwmapi=n,b" %command%`

To uninstall, delete `dwmapi.dll` and the `ue4ss` folder, then clear the launch option.

The log is `ue4ss/UE4SS.log`; look for `[SecretSense]`.

## Test copy

`tools/run-test-copy.sh` runs a separate copy of the game and Proton prefix in `~/.cache/queens-domain-test`, so real saves and Steam Cloud are not involved.

## License

MIT, see [LICENSE](LICENSE). `tools/extractor/` is by Kulizon, also MIT, with its own [license](tools/extractor/LICENSE). The screenshots show the game, whose artwork belongs to its makers.
