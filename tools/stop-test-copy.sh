#!/bin/bash
WINEPREFIX="$HOME/.cache/queens-domain-test/compat/pfx" "$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin/wineserver" -k; sleep 3; pgrep -f '^./QueensDomain-Win64' || echo stopped
