#!/bin/bash
# Checks the proofs of the core's rules, without Bazel, on x86-64 Linux.
#   prove.sh KIT SOURCE WORK [logic|core|rules]     no step: all three; each is kept in WORK and reused
# KIT holds rattle. SOURCE is github.com/anthropics/rattle at the kit's revision (its antt/ and rattle/ folders).
# logic: Rattle's own logic, once per compiler. core: the contracts of the library's `core`, once. rules: ours.
set -euo pipefail
kit=$(realpath "$1") source=$(realpath "$2") work=$(realpath -m "$3") only=${4:-} here=$(realpath "$(dirname "$0")")
mkdir -p "$work"; threads=${THREADS:-3}; export LC_ALL=C
wants() { [ -z "$only" ] || [ "$only" = "$1" ]; }

# Name and folder, in the order of bazel/BUILD.bazel: each after those that it imports.
libraries=(std=antt/lib native=antt/lib/native collections=antt/port/collections seplogic=antt/port/seplogic
  RattleIntegers=semantics/integers RattleTrees=semantics/trees RattleIeee=semantics/ieee RattleLanguage=semantics/language
  RattleTypeCheck=guarantees/typecheck RattleMemory=semantics/memory RattleDenotation=semantics/denotation
  RattleMachine=semantics/machine RattleGuarantees=guarantees RattleLinuxInputs=linux/inputs RattleAssembly=assembly
  RattleRoutines=routines RattleCallTable=linux/table RattleLinux=linux/calls RattleAssertions=assertions RattleTriples=triples
  RattleOwnership=ownership RattleSpecs=specs RattleLinuxSignatures=linux/signatures RattleDescriptions=descriptions
  RattleGenerated=generated RattleSep=sep RattleTypes=types RattleContracts=contracts RattleStatements=statements
  RattleCoroutines=coroutines RattleTyping=typing RattleFutures=futures RattleGlue=glue reals=antt/lib/reals
  RattleFloats=floats RattleForeign=foreign RattleSwapping=swapping text=antt/lib/native-text RattleChecker=checker
  RattleLinuxDescriptors=linux/descriptors RattleReordering=reordering)
logic=(); rm -f "$work/hashes.new"
for it in "${libraries[@]}"; do
  folder=${it#*=}; [[ $folder = antt/* ]] || folder=rattle/logic/$folder
  logic+=(--logic "${it%%=*}=$source/$folder/src")
  if [ ! -s "$work/hashes" ]; then
    mapfile -t files < <(cd "$source/$folder/src" && find -L . -name '*.antt' | sed 's|^\./||' | sort)
    bash "$source/rattle/bazel/hash_library.sh" "${it%%=*}" "$source/$folder/src" "${files[@]}" >> "$work/hashes.new"
  fi
done
[ -s "$work/hashes" ] || mv "$work/hashes.new" "$work/hashes"
r() { local step=$1; shift; "$kit/rattle" "$step" --threads "$threads" --logic-hashes "$work/hashes" "${logic[@]}" "$@"; }

if wants logic && [ ! -e "$work/logic.done" ]; then
  r logic --crate-name logic --output "$work/logic"; touch "$work/logic.done"
fi

# A crate's contracts read its specs and lemmas, and the proofs that give its impls' members.
named() { # <option> <folder> <crate folder>
  (cd "$3" && [ ! -d "$2" ] || find "$2" -name '*.antt' | sort) | while read -r f; do
    if [ "$2" = lemmas ]; then echo "$1"; echo "Lemmas/${f#lemmas/}=$3/$f"; else echo "$1"; echo "${f#"$2"/}=$3/$f"; fi
  done
}
if wants core && [ ! -e "$work/core.done" ]; then
  core=$source/rattle/library/core
  mapfile -t files < <(named --antt specs "$core"; named --antt lemmas "$core"
    (cd "$core" && find proofs/Impls.antt proofs/Impls -name '*.antt' 2>/dev/null | sort) | while read -r f; do echo --antt; echo "../$f=$core/$f"; done)
  "$kit/rattle" interface --crate-name core --library-crates core --output "$work/core.rti" --codegen-output "$work/core.rtc" "$core/src/lib.rt"
  r contracts --crate-name core --library-crates core --checked-logic "$work/logic" --untracked "${files[@]}" --output "$work/core.contracts" "$core/src/lib.rt"
  touch "$work/core.done"
fi
if wants rules; then
  rules=$here/rules
  "$kit/rattle" interface --crate-name rules --interface "$work/core.rti" --codegen-interface "$work/core.rtc" --output "$work/rules.rti" --codegen-output "$work/rules.rtc" "$rules/src/lib.rt"
  mapfile -t specs < <(named --spec specs "$rules"); mapfile -t proofs < <(named --antt proofs "$rules")
  rm -f "$work/rules.theorem"
  r theorem --crate-name rules --checked-logic "$work/logic" --untracked --interface "$work/core.rti" --contracts "$work/core.contracts" \
    "${specs[@]}" "${proofs[@]}" --output "$work/rules.theorem" "$rules/src/lib.rt"
  echo "proved: rules ($(sha256sum "$work/rules.theorem" | cut -c1-16))"
fi
