#!/bin/bash
# start the test copy and load the copied save; then use con.sh
T=~/.cache/queens-domain-test; W=$T/game/QueensDomain/Binaries/Win64/ue4ss; export OMARCHY_AGENT_DESKTOP=0
k() { omarchy agent computer key "$@" --window steam_app_1799840 --no-changes >/dev/null 2>&1; }
omarchy agent computer launch $T/run.sh | head -1; sleep 45
for i in $(seq 1 14); do grep -q 'DevProbe\] confirm' $W/UE4SS.log && break; k Return; sleep 6; done
grep 'DevProbe' $W/UE4SS.log | tail -3
