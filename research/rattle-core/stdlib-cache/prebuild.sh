#!/bin/bash
# Build Rattle's standard library once, so programs stop recompiling it.
#   prebuild.sh KIT OUT     KIT holds rattle and library/; OUT receives <crate>.rti .rtc .rtb .rtg .rts
# Afterwards a program names each library crate by its .rti (rattle's own "already built" form,
# compiler/backend/README.md): core=OUT/core.rti ... std=OUT/std.rti app=main.rt,core,std
# Same recipe as upstream tools/profile/train.sh, minus the baseline objects; library objects at O3.
set -eu
kit=$(cd "$1" && pwd); out=$(mkdir -p "$2" && cd "$2" && pwd)
libs=(core os access global alloc heap std); list=$(IFS=,; echo "${libs[*]}")
r() { "$kit/rattle" "$@" --library-crates "$list" --threads "$(nproc)"; }
below=()
for c in "${libs[@]}"; do
  root=$kit/library/$c/src/lib.rt
  ifs=(); for b in "${below[@]}"; do ifs+=(--interface "$out/$b.rti" --codegen-interface "$out/$b.rtc"); done
  rtg=(); for b in "${below[@]}"; do rtg+=("$out/$b.rtg"); done
  r interface --crate-name "$c" --output "$out/$c.rti" --codegen-output "$out/$c.rtc" "${ifs[@]}" "$root"
  r bodies --crate-name "$c" --output "$out/$c.rtb" "${ifs[@]}" "$root"
  r export --crate-name "$c" --output "$out/$c.rtg" "$out/$c.rtb"
  r object --crate-name "$c" --output "$out/$c.rts" -O3 "$out/$c.rtb" "${rtg[@]}"
  below+=("$c")
done
"$kit/rattle" --version 2>/dev/null > "$out/COMPILER" || sha256sum "$kit/rattle" | cut -c1-64 > "$out/COMPILER"
echo "prebuilt ${#libs[@]} crates into $out"
