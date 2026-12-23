#!/bin/bash
# snap.sh <out.png> : the game's own screenshot, UI included
T=~/.cache/queens-domain-test; D='/home/dlb/.cache/queens-domain-test/compat/pfx/drive_c/users/steamuser/AppData/Local/QueensDomain/Saved/Screenshots/WindowsNoEditor'
rm -f "$D"/old.png; for x in "$D"/*.png; do cp "$x" "$D/keep.jpgx"; rm "$x"; done
$T/tools/con.sh $T/tools/shot.lua >/dev/null; for i in $(seq 1 20); do sleep 0.5; f=$(ls "$D"/*.png 2>/dev/null | head -1); [ -n "$f" ] && break; done; sleep 1; magick "$f" -alpha off "$1"; file "$1"
