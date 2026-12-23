#!/bin/bash
# keys.sh <key>... : press keys in the hidden test window, held 90 ms like a finger does.
# Not `omarchy agent computer key`: its key releases get lost here, and UE4SS then sees a key that never comes up.
export DISPLAY=:0; f=$(xdotool getwindowfocus)
[ "$(xdotool getwindowclassname $f)" = steam_app_1799840 ] && [ "$(xdotool getwindowpid $f)" = "$(pgrep -f '^./QueensDomain-Win64|QueensDomain-Win64-Shipping.exe -windowed' | xargs -n1 | grep -x "$(xdotool getwindowpid $f)")" ] || { echo "test window has no focus"; exit 1; }
for x in "$@"; do xdotool keydown "$x" sleep 0.09 keyup "$x"; sleep 0.25; done
