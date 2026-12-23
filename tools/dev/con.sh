#!/bin/bash
# con.sh <file.lua | -> : run Lua in the live test copy and print what it logs
T=~/.cache/queens-domain-test; W=$T/game/QueensDomain/Binaries/Win64/ue4ss; D=$W/Mods/DevProbe/Scripts
n=$(wc -l < $W/UE4SS.log); { cat "${1:--}"; echo; echo "-- $(date +%s%N)"; } > $D/cmd.tmp; mv $D/cmd.tmp $D/cmd.lua
for i in $(seq 1 40); do sleep 0.5; tail -n +$((n+1)) $W/UE4SS.log | grep -qE 'DevProbe\] (done|ERR|syntax)' && break; done
tail -n +$((n+1)) $W/UE4SS.log | cut -c1-600
