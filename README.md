# Queen's Domain mods

Personal, unofficial mods for the PC version of Queen's Domain, made for keyboard and mouse and tested on Linux with Proton. They contain no game files. Spoiler warning: `data.lua` lists where every find is, without names except those of the five keys that open locked chests, and `clue_texts.lua` holds all the clues.

## SecretSense

Helps you find what the game barely marks. A marker on the game's compass points to the next worthwhile find, and a short verdict under it says whether to stay or move on. It never shows names, and it does not change anything in the game or the save.

`H` shows or hides everything. `L` opens the legend. `N` skips to the next find. `C` shows a clue, `V` a stronger one. Everything fades and zooms in together with the game's own HUD, and hides with it in menus, cutscenes and photo mode.

### Verdict

Two lines under the compass about the area you are in:

- "11 worth finding, +7 for later": there is more to find here now.
- "Done for now, 7 for later": move on and come back.
- "Done here, only small stuff left" (or "everything found"): move on. "The rest is switched off" means something bigger is left of a type you turned off.

It counts the types that are on in the legend. A chest or crate counts when something in it is of a type that is on, or when the data does not say what is inside. "Worth finding" can still need a puzzle or a fight first.

### Compass

![Marker, verdict and legend](docs/compass.png)

- One marker on the rim of the game's own compass points to the nearest find of the types that are on, up to 100 m away in the area you are in. The top of the rim is straight ahead. It points in a straight line, through walls.
- The color is the type. Within 10 m, in the same room or cave, the marker becomes a glow that gets brighter as you get closer. The last bit is up to you: some finds are disguised. A small tick means more than 4 m above or below.
- Star Lizards run away and can fall off ledges. The marker follows the living one. Until the game has spawned it, they show its home.
- If a glow seems wrong, look for the last `glow:` line in `ue4ss/UE4SS.log`: it says what type of find it was for, where, and how far away.
- Close but no glow means there is a wall in between: the marker keeps pointing, but the way in is somewhere else.
- Most secret doors (81 of 89) open from one side only. Those get no marker from afar. They glow once you are within 10 m and can walk up to the side that opens. Until then they do count in the verdict.
- The 4 secret doors that only open with levers elsewhere are never pointed at.
- No marker means nothing of those types is left within reach, apart from finds for later: those behind a gate you cannot open yet, in locked chests you have no key for, or too far to dash to.
- `N` skips to the next find. Once all have been skipped, or in another area, it starts over.
- `L` opens the legend: how many finds of each type are left in this area for now. Up, Down and Enter turn types on and off, for both the compass and the verdict. The camera is held while it is open, because the game also turns it with the arrow keys. The choices are kept in `choices.txt` in the mod folder.
- For 20 chests the data does not say what is inside; the compass points to those too. A chest that only holds things of types that are off is left out, also of the count in the legend.

Settings, including which types to look for, are in `mods/SecretSense/Scripts/config.lua`.

### Clues

![A clue under the verdict](docs/clue.png)

- `C` shows or hides a clue about the find the compass points at, a gentle one at first. `V` steps to a stronger one; the last one nearly gives it away, and after that it starts again at the first.
- While clues are shown they follow the compass: a new find starts with its gentlest clue, and a find you come back to is at the clue where you left it. `N` skips to another find, and so to another clue.
- When the compass points at nothing, the clue is about the nearest find further away in the area, or a secret door the compass leaves out. When nothing is left there for now, it names another area that still has something, but only one where you found something before.
- Clues are written for 58 finds: the ones that were left in one save on the Isle of Neasied with Umbada's Islet and in the Obmuer Temple. All other finds only get their distance and height, and sometimes what kind of thing to look for.
- To switch clues off, set `clue_key = false` in `config.lua`. They are also off every time the game starts, until you press `C`.

### How it counts

- `data.lua` lists all 1,751 one-time finds in the game with their save IDs. The running save lists the IDs that are done, so the counts are exact and change the moment you pick something up.
- A closed chest, or a crate with something in it, counts as one. Once open, anything you leave inside counts.
- "For later" is the game's own tag for finds that are meant to be reached later, plus everything behind a gate you cannot open yet, every locked chest you do not have the key for, and what is too far to dash to. They are kept out of "worth finding", and the compass ignores them. The game does not say what its tag waits for, so those finds stay "for later" until you pick them up.
- `data.lua` knows 78 gates and sealed walls that need a key, a lever or a boss, and the 186 finds in the closed-off spaces behind them. Those finds are "worth finding" once the gate is open, or once you have what opens it: you carry the key, you own enough of the keys that can be moved from one gate to another (also while they are in another gate) and can walk to the slots, or you can walk to the lever. If the player can walk up to such a find anyway, its space counts as open until the save slot changes or the game restarts.
- The game's own tag misses some finds that are too far away at first. `tools/out_of_reach.txt` lists 16 of them, with the number of dashes in a row each takes. They become "worth finding" once you have that many wind gems, or one of the two items that make up for them. The list only covers the Isle of Neasied with Umbada's Islet, and the Obmuer Temple.
- 9 chests need a key. Such a chest is "worth finding" while you carry its key. Once the key is used up, another chest for the same key goes back to "for later".
- Whether a wall is in between is worked out in the game: it feels its way to the find in steps of a metre, up to 8 m longer than the straight line. For a one-way secret door it feels its way to the spot in front of the side that opens; the door itself says which side the player is on.
- An area is one of the game's map sections. Outdoors the terrain is shared, so the nearest find decides which section you are in.

### What it leaves out

- Enemy drops, shop stock, notes, empty crates, and secret walls the game does not count (ordinary gates and puzzle doors).
- 100 shimmer coins that belong to a quest fountain.
- "Worth finding" still includes finds that need a puzzle, a fight or a longer way round first. Outside the Isle of Neasied and the Obmuer Temple it can also include finds that are still too far away.

### Changing it

- `finds.lua` counts, gives the verdict, knows the gates and picks the compass target, `reach.lua` checks for walls, `compass.lua` draws with the help of `ui.lua`, `clues.lua` picks the clue and `clue_texts.lua` holds the written ones, `choices.lua` keeps the legend's choices, `save.lua` reads what the save says is found and carried, `main.lua` reads the game and the keys. Run `lua tests/finds_test.lua` and `lua tests/clues_test.lua` after a change.
- `tools/make_art.sh` draws the marker, glow and tick in `mods/SecretSense/art/`.
- After a game update, run `python3 -I tools/build_data.py` to rebuild `data.lua`. It takes about ten minutes, 20 GB of memory and gcc: `tools/rooms/` fills the whole level geometry with every locked gate shut, to see which finds are closed off. Finds that are too far away go in `tools/out_of_reach.txt` by hand.
- `tools/extractor/` is copied from [queens-domain-completionist](https://github.com/Kulizon/queens-domain-completionist) (MIT). It is only used to build the data, and is not part of the mod.
- Start the test copy only through `tools/dev/no-steam.sh`. Connected to Steam, moving the player around unlocks achievements on the real account. Without Steam the saves are in `SaveGames/` itself, not in the folder with the Steam ID.
- `tools/dev/` drives the test copy: `redeploy.sh out.png` starts it, without key presses, with this repo's mod, `con.sh file.lua` runs Lua in the live game, `snap.sh out.png` takes the game's own screenshot, `keys.sh h l` presses keys (only when the test window has focus), `twin.lua` loads a second copy of the mod whose keys can be called from the console (`K.H()`), and `audit.lua` compares the data with the live world.

### Tested

In the test copy on 2026-12-22, with a copy of the real save:

- All finds in the loaded sections existed in the live world at the listed place. Collected pickups were gone.
- Picking up an item, opening a chest, breaking a crate and taking the contents each changed the counts correctly.
- One update takes under 1 ms, twice a second.
- Over eight minutes of moving every 1.5 seconds without a crash, then five more on the final version. Quitting to the title and loading again also worked.

Compass, in the test copy on 2026-12-23:

- The marker matched the game's own look-at direction when facing a find and with the find 90 degrees to the right.
- Glow, height tick, skipping, all modes, the legend and saved choices (also after a restart) worked. The arrow keys moved only the legend while it was open and turned the camera again after it closed.
- Pausing or going to the title screen closed the legend and freed the camera. Loading the save again worked.
- Sharp at 900p and 4K. The marker costs about 0.13 ms per frame.
- 12 minutes with a jump every 1.5 seconds and 4 random key actions a second, without an error or crash.

Gates, walls and the brighter glow, in the test copy on 2026-12-23:

- Behind a locked gate: no marker and no glow outside. Placed inside: a glow. Back outside, now counted as open: the marker, but no glow through the wall.
- From spots 3 m away with a clear view, the wall check said "same room" for 1,086 of 1,098 finds in all sections. The rest are mostly small things on shelves; they keep the marker instead of the glow.
- The wall check did not get through any locked gate. For the big boss door (its entrance and exit) the test was not conclusive.
- None of the finds collected in the real save lies behind a gate the data calls locked.
- 6.5 minutes with a jump every 1.5 seconds and 4 random key actions a second, without an error. 0.11 ms per frame on average, 4 ms at most.

Following lizards, in the test copy on 2026-12-26: a lizard that had run off and dropped 17 m was shown below and to the side instead of glowing at its empty home. Killing it counted at once.

One-way secret doors, in the test copy on 2026-12-26: at a door that only opens from inside, the outside showed no marker for it and the inside showed the glow, facing the door or not. For the 22 one-way doors whose area was loaded, the side they face was always the side that opens, and none of the 15 closed ones could be "walked up to" from the other side. The other 55 were not checked in the game. 2.5 minutes of stress without errors.

Verdict and legend counts, in the test copy on 2026-12-28, with a copy of the real save: picking up an upgrade lowered the verdict at once; it followed the player into two other areas; turning types off and on changed it, and the choices were saved; `H` hid and showed everything; pausing hid it and closed the legend; sharp at 900p and 4K. One minute with a jump every second and 4 random key actions a second, without an error. The keys were called from the console, not pressed. "Done for now" and "everything found" were only seen in `tests/`.

A false glow, in the test copy on 2026-12-31, with a copy of the real save: moving from a chest to a spot 55 m away gave a steady gold glow at nothing. The game had removed a star lizard far away, and until it was cleaned up it claimed to be at 0, 0, 0, which was 3 m from the player. With the fix the same walk gave no glow, and a living lizard still did.

Locked chests, on the same day: without the key the chest was for later and had no marker; with the key added to the inventory it was worth finding, got the marker and glowed up close; with the key used up it was for later again. The Travel list left it out too (checked without the key). Only tried with one of the nine chests, and by changing the inventory, not by finding or using a key.

What can really be reached, in the test copy on 2026-12-31, with a copy of a save with three wind gems: a search tried walking, jumping, the uppercut and every dash from the places already visited, through the Isle of Neasied with Umbada's Islet and the Obmuer Temple. As a check, it found its own way to all 35 places used or emptied before that were not starting points (three of them, two doors and a button in a wall, to within 2.5 m). It reached none of the finds the game tags for later on the isle, but three in the temple; those stay for later, as the game says.

- Of the 46 finds that counted as "worth finding" there, 16 could not be reached yet. 7 others counted as for later, but could be reached. After the change 37 are "worth finding".
- Of those 37, the search reached 33 and three more are secret doors it stood in front of. One follows a published guide, as do 8 of the 16 in `out_of_reach.txt`.
- In the running game: next to a relic that takes five dashes there was no glow with three gems, a glow with five, and none with three again. Finds behind a lever and behind a gate for two movable keys got their glow.
- The search does not know the lunge of one sword, and does not fight. A find behind a boss counts as "worth finding" when the boss can be fought now. One find only appears after something else has happened first; it counts as "worth finding" too.

Clues, in the test copy on 2027-01-01, with a copy of the real save: `V` stepped through the clues and round to the first, `C` hid them and brought them back where they were, and the next find started gently; the legend and `H` hid it; another area was named where nothing was left. Readable against a bright sky at 900p and 4K. 55 seconds with a jump every second and 4 random key actions a second, without an error. The keys were called from the console, not pressed. All 37 finds that were "worth finding" in the two areas have a written clue, and so do all 47 that would be with five wind gems. The clues come from walks and searches through the game and a published guide. They were not followed step by step by a player.

Not tested: sections later in the game while playing them. The 74 more finds that now wait behind doors in the castle come from the game's files and were not tried.

### UE4SS notes

- `KismetRenderingLibrary:ImportFileAsTexture2D` loads a PNG from the mod folder, so the mod needs no packed assets.
- Send test keys with `tools/dev/keys.sh`. Keys from `omarchy agent computer key` can stay "down" for UE4SS, which then ignores the next press.

- Never use `LoopAsync` (deprecated). It runs Lua on a second thread without the game-thread lock while sharing the same Lua memory. This crashed the game on 2026-12-22 after 23 minutes. Under stress in the test copy it crashed within 20 seconds; `LoopInGameThreadWithDelay` did 106,000 runs in 221 seconds without a crash.
- Use `UEHelpers.GetEngine().GameInstance` as the widget owner. `UEHelpers.GetGameInstance()` can return an instance with no viewport in the game world.

## AutoSave

The game only saves at crystals, and dying takes you back to that save. This small separate mod saves in between, with the game's own save function.

- It saves every 2 minutes while you play, and within about 15 seconds after something was found, opened or beaten. It takes about 4 ms.
- After a death you are at your last crystal with full health, and keep everything found up to the last autosave. Things you used up stay used up, and enemies you beat stay beaten until the game brings them back.
- It waits while you are in a menu, in mid-air, dead, resting, in a locked arena, or in a zone where the game blocks its own temporary saves.
- Before it writes over a save made at a crystal, it copies that save to `AutoSave/saves/` (the last 5). If that copy fails, it does not save. To go back to one: close the game and copy it over `World0.sav` in the game's save folder.
- Unlike SecretSense, this mod writes to your save. To stop it, delete `AutoSave/enabled.txt`. The times are in `mods/AutoSave/Scripts/config.lua`.

Tested in the test copy on 2026-12-26: a death with 30 health brought back all 260 finds and actions at the crystal with full health; the kept copy was identical to the crystal save; nothing was saved in a blocked zone; more than 5 minutes of jumping around and random keys with 8 autosaves and no errors. The deaths were made by calling the same steps as the game over screen. Not tested: boss fights.

## Travel

The crystals have no fast travel for most of the game. This small separate mod adds a Travel button to every crystal's menu, above Leave. It opens the travel screen the game already has. The idea comes from [Monument Fast Travel](https://www.nexusmods.com/queensdomain/mods/155); the code is our own.

![The list of crystals](docs/travel.png)

- You can only travel to crystals you have found. The button appears once you have found two. Crystals you have not found are left out of the list instead of shown as "???".
- With SecretSense installed, each crystal shows how many finds are worth finding around it, or "done for now" or "done". Like the verdict it counts the types that are on in the legend (`L`). A find counts for the nearest crystal, in its own map section first. Without SecretSense the list has no numbers.
- After travelling, a death brings you back to the crystal you travelled to. The game's own travel leaves that at the crystal you came from.
- Holding Enter too long does not pick a destination by accident.
- Where the game does not allow travel, there is no button.
- The numbers, the hidden "???" lines, the return point and the button text can be changed in `mods/Travel/Scripts/config.lua`. To stop the mod, delete `Travel/enabled.txt`.

`python3 -I tools/build_crystals.py` rebuilds `crystals.lua` after a game update. Run `lua tests/travel_test.lua` after a change.

Tested in the test copy on 2026-12-27, with a copy of the real save: travelling with the keyboard; 8 random trips in a row, each arriving at the right crystal; saving after a trip and starting the game again at that crystal; opening the menu 25 times; closing the list and opening it again; holding Enter; resting first; running without SecretSense. Mouse clicks were only tested by calling the same steps. Not tested: gamepad, and places where the game forbids travel.

The numbers following the legend, in the test copy on 2026-12-28: all seven found crystals showed the expected number, and turning a type off changed them the next time the list opened.

## Tested with

Queen's Domain 1.01.08a (Unreal Engine 4.27), Proton Experimental, UE4SS v4.0.0.

## Install

1. Extract `UE4SS_v4.0.0.zip` from https://github.com/UE4SS-RE/RE-UE4SS/releases into `QueensDomain/QueensDomain/Binaries/Win64/`.
2. In `ue4ss/Mods/mods.txt`, set the bundled mods to `0`.
3. Copy the folders in `mods/` into `ue4ss/Mods/`. When updating, keep `SecretSense/choices.txt` and `AutoSave/saves/`.
4. Set the Steam launch option: `WINEDLLOVERRIDES="dwmapi=n,b" %command%`

To uninstall, delete `dwmapi.dll` and the `ue4ss` folder, then clear the launch option.

The log is `ue4ss/UE4SS.log`; look for `[SecretSense]`, `[AutoSave]` and `[Travel]`.

## Test copy

`tools/run-test-copy.sh` runs a separate copy of the game and Proton prefix in `~/.cache/queens-domain-test`, so real saves and Steam Cloud are not involved.

## License

MIT, see [LICENSE](LICENSE). `tools/extractor/` is by Kulizon, also MIT, with its own [license](tools/extractor/LICENSE). The screenshots show the game, whose artwork belongs to its makers.
