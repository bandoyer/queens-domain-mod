#!/bin/bash
# start the test copy and load the copied save, without sending any keys; then use con.sh
T=~/.cache/queens-domain-test; W=$T/game/QueensDomain/Binaries/Win64/ue4ss; H=$(dirname "$0"); export OMARCHY_AGENT_DESKTOP=0
grep -q no-steam.sh ~/.cache/queens-domain-test/run.sh || { echo "run.sh must start the game through no-steam.sh"; exit 1; }
rm -f $W/UE4SS.log # so the waits below cannot see the last run
omarchy agent computer launch $T/run.sh | head -1; sleep 5
for i in $(seq 1 60); do grep -q "DevProbe\] console" $W/UE4SS.log && break; sleep 1; done; sleep 6
for i in $(seq 1 30); do "$H/con.sh" "$H/play.lua" | grep -q 'chose slot' && break; sleep 5; done
for i in $(seq 1 15); do
    sleep 4; grep -q 'DevProbe\] confirm' $W/UE4SS.log || "$H/con.sh" "$H/confirm.lua" >/dev/null
    echo 'log(UEHelpers.GetPlayer():GetFullName())' | "$H/con.sh" - | grep -q FS_Full_PlayerChar && echo "in the game" && break
done
