#!/bin/bash
# no-steam.sh cmd... : run something that cannot reach the running Steam client (no network, no Steam pipe, no shared memory).
# Without this the test copy unlocks achievements on the real account.
exec bwrap --dev-bind / / --unshare-net --unshare-ipc --tmpfs /dev/shm \
  --ro-bind-try /dev/null "$(readlink -f ~/.steam/steam.pipe)" --ro-bind-try /dev/null "$(readlink -f ~/.steam/steam.pid)" --die-with-parent "$@"
