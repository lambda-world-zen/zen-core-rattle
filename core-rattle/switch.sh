#!/bin/bash
# Which core seals agents in on this machine?   sudo switch.sh rattle | rust | status
# Both stay installed. Takes effect at each agent's next turn; nothing restarts and running turns are untouched.
set -euo pipefail
bin=${ZEN_CORE_DIR:-/usr/local/bin}
case ${1:-status} in
  rattle|rust)
    # The first time, the Rust core is still the plain file `zen-core`.
    [ -L "$bin/zen-core" ] || [ ! -f "$bin/zen-core" ] || cp -p "$bin/zen-core" "$bin/zen-core-rust"
    test -x "$bin/zen-core-$1" || { echo "no $bin/zen-core-$1" >&2; exit 1; }
    ln -s "zen-core-$1" "$bin/zen-core.new"; mv -Tf "$bin/zen-core.new" "$bin/zen-core";;
  status) ;;
  *) echo "usage: switch.sh rattle | rust | status" >&2; exit 2;;
esac
readlink "$bin/zen-core" || echo "zen-core-rust (plain file)"
