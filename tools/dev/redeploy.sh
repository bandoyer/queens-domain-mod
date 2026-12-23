#!/bin/bash
# redeploy.sh <out.png> [setup.lua] : fresh start with the repo's mod, then a picture
T=~/.cache/queens-domain-test; W=$T/game/QueensDomain/Binaries/Win64/ue4ss; $T/stop.sh; rm -f $W/Mods/DevProbe/Scripts/cmd.lua
rm -rf $W/Mods/SecretSense; cp -r ~/Work/queens-domain-mod/mods/SecretSense $W/Mods/; $T/tools/enter.sh; sleep 12; $T/tools/con.sh $T/tools/win.lua >/dev/null; sleep 2
[ -n "$2" ] && $T/tools/con.sh $2 && sleep 4; $T/tools/snap.sh $1; grep 'SecretSense\]' $W/UE4SS.log
