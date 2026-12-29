#!/bin/bash
# Builds Zen's Rattle core for x86-64 Linux.
#   build.sh KIT STD OUT [-O3]    for arm64 Linux, from arm64/build.sh: SYS=arm64/sys.rt TARGET=aarch64-linux
# KIT holds rattle, STD the prebuilt library (research/rattle-core/stdlib-cache/prebuild.sh)
# Starting a program needs execv, which Rattle has no system call for, so the system's linker adds the C library.
set -euo pipefail
kit=$(realpath "$1") std=$(realpath "$2") out=$(realpath -m "$3") level=${4:-}
cd "$(dirname "$0")"; work=$(mktemp -d); trap 'rm -r "$work"' EXIT
libs=(core os access global alloc heap std); ifs=() rtg=() rts=()
for c in "${libs[@]}"; do ifs+=(--interface "$std/$c.rti" --codegen-interface "$std/$c.rtc"); rtg+=("$std/$c.rtg"); rts+=("$std/$c.rts"); done
r() { "$kit/rattle" "$1" --crate-name "$crate" --library-crates "$(IFS=,; echo "${libs[*]}")" "${@:2}"; }
# The proved rules first: prove.sh checks this same source.
crate=rules
r interface --output "$work/rules.rti" --codegen-output "$work/rules.rtc" "${ifs[@]}" rules/src/lib.rt
r bodies --output "$work/rules.rtb" "${ifs[@]}" rules/src/lib.rt
r export --output "$work/rules.rtg" "$work/rules.rtb"
r object --output "$work/rules.rts" $level "$work/rules.rtb" "${rtg[@]}"
ifs+=(--interface "$work/rules.rti" --codegen-interface "$work/rules.rtc"); rtg+=("$work/rules.rtg"); rts+=("$work/rules.rts")
crate=zen_core; root=${SRC:-}
if [ -z "$root" ]; then cp -r src "$work/src"; root=$work/src/main.rt; [ -z "${SYS:-}" ] || cp "$SYS" "$work/src/sys.rt"; fi
r interface --output "$work/a.rti" --codegen-output "$work/a.rtc" "${ifs[@]}" "$root"
r bodies --output "$work/a.rtb" "${ifs[@]}" "$root"
r object --output "$work/a.rts" $level "$work/a.rtb" "${rtg[@]}"
if [ -n "${TARGET:-}" ]; then
  r link --unproved --output "$out" --target "$TARGET" "${rts[@]}" "$work/a.rts"; exit
fi
r imports --output "$work/imports.o" "${rts[@]}" "$work/a.rts"
cc "$work/imports.o" -o "$work/image"
r link --unproved --output "$out" --image "$work/image" "${rts[@]}" "$work/a.rts"
