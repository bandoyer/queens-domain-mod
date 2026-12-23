#!/bin/bash
WINEPREFIX=/home/dlb/.cache/queens-domain-test/compat/pfx "/home/dlb/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin/wineserver" -k; sleep 3; pgrep -f '^./QueensDomain-Win64' || echo stopped
