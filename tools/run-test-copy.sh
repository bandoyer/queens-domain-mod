#!/bin/bash
# Runs the throwaway copy only: separate game folder, separate prefix, no Steam Cloud.
T=~/.cache/queens-domain-test; S=~/.local/share/Steam; C=$S/steamapps/common
export STEAM_COMPAT_DATA_PATH=$T/compat STEAM_COMPAT_CLIENT_INSTALL_PATH=$S SteamAppId=1799840 SteamGameId=1799840 DISPLAY=:0
export DXVK_CONFIG="dxgi.syncInterval=0"
export WINEDLLOVERRIDES="${QD_DLL:-dwmapi=n,b}" PROTON_LOG=1 PROTON_LOG_DIR=$T
cd $T/game/QueensDomain/Binaries/Win64
exec "$C/Proton - Experimental/proton" waitforexitandrun $PWD/QueensDomain-Win64-Shipping.exe -windowed -ResX=1280 -ResY=720 -nosound > $T/run.log 2>&1
