#!/bin/bash
# Builds Zen's Rattle core for x86-64 Linux.
#   build.sh KIT STD OUT [-O3]    KIT holds rattle, STD the prebuilt library (research/rattle-core/stdlib-cache/prebuild.sh)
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
crate=zen_core
r interface --output "$work/a.rti" --codegen-output "$work/a.rtc" "${ifs[@]}" "${SRC:-src/main.rt}"
r bodies --output "$work/a.rtb" "${ifs[@]}" "${SRC:-src/main.rt}"
r object --output "$work/a.rts" $level "$work/a.rtb" "${rtg[@]}"
r imports --output "$work/imports.o" "${rts[@]}" "$work/a.rts"
cc "$work/imports.o" -o "$work/image"
r link --unproved --output "$out" --image "$work/image" "${rts[@]}" "$work/a.rts"
