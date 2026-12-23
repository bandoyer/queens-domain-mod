# Queen's Domain mod (test)

`mods/ProgressProbe` is a small UE4SS Lua mod. It reads `TotalChestsOpened` from the game's live save object and shows it in the top-left corner. It never changes game state or save files.

## Tested

- Queen's Domain 1.01.08a (Unreal Engine 4.27), Proton Experimental, UE4SS v4.0.0
- Loads, and shows the text on the title and File Select screens. The value matched the save file.
- Unresolved: at the "Load slot 1?" prompt the hidden test window stopped responding and used almost no CPU. Either the game hung or it was idle because it was hidden. No control run without the mod was done.
- Not tested: inside the game world, the count changing after opening a chest, or a launch through Steam.

## Install

1. Extract `UE4SS_v4.0.0.zip` from https://github.com/UE4SS-RE/RE-UE4SS/releases into `QueensDomain/QueensDomain/Binaries/Win64/`.
2. In `ue4ss/Mods/mods.txt`, set the bundled mods to `0`.
3. Copy `mods/ProgressProbe` into `ue4ss/Mods/`.
4. Set the Steam launch option: `WINEDLLOVERRIDES="dwmapi=n,b" %command%`

To uninstall, delete `dwmapi.dll` and the `ue4ss` folder, then clear the launch option.

The log is `ue4ss/UE4SS.log`; look for `[ProgressProbe]`.

## Test copy

`tools/run-test-copy.sh` runs a separate copy of the game and Proton prefix in `~/.cache/queens-domain-test`, so real saves and Steam Cloud are not involved.
