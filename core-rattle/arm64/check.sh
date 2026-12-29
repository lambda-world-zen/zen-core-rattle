#!/bin/bash
# In the Mac's Linux machine, as root: the escape checks under the settings that the live node's service has.
#   check.sh ROOT    ROOT is a disk with bash, git, python3, bubblewrap, and /t holding core/, core-rattle/ and the cores.
# Load the profile zen-mini-bwrap first (deploy/node/mini-core.sh).
set -uo pipefail
root=$1; view=(); [ "$root" = / ] || view=(-p RootDirectory="$root"); mkdir -p "$root/home/node"
service() {
  systemd-run --wait --collect --pipe --quiet \
    -p AppArmorProfile=zen-mini-bwrap "${view[@]}" -p MountAPIVFS=yes -p PrivateDevices=yes \
    -p NoNewPrivileges=yes -p "CapabilityBoundingSet=CAP_SETUID CAP_SETGID" -p ProtectSystem=strict \
    -p 'TemporaryFileSystem=/home/node:uid=1000,gid=1000,mode=0700,size=256M' -p 'TemporaryFileSystem=/tmp:mode=1777,size=128M' \
    -p MemoryMax=1G -p TasksMax=256 -p RuntimeMaxSec=170 --setenv=HOME=/home/node --setenv=PATH=/usr/local/bin:/usr/bin:/bin \
    /usr/bin/setpriv --reuid=1000 --regid=1000 --clear-groups /bin/bash -c "$@"
}
for core in zen-core-rust zen-core-rattle; do
  service 'cd "$HOME"; mkdir -p work/deep .codex .claude/projects; echo sentinel | tee .codex/auth.json > .claude/.credentials.json; git config --global user.name x
    export ZEN_SCRATCH=$HOME/work/deep
    for cli in codex claude; do for o in "--read-own" "--read-own --hide-sign-in" "--read-own --no-network" "--read-own --no-network --hide-sign-in"; do
      echo "$0 $cli $o: $(CORE_OPTIONS=$o timeout 40 bash /t/core/check.sh /t/$0 $cli $HOME/.$cli 2>&1 | awk "/^pass/{n++;next}{print}END{print n\" pass\"}" | cut -c1-140 | tr "\n" ";")"
    done; done
    python3 /t/core-rattle/tests/doors.py /t/$0 $HOME/work/deep $HOME/.claude' "$core"
done
