#!/bin/bash
# Builds the core for arm64 Linux, on arm64 Linux (on a Mac, in its small Linux machine: a node:24-bookworm-slim container
# with gcc libc6-dev binutils patch python3 git). Run it in an empty folder that also holds a copy of the Zen repository's
# core-rattle/, deploy/rattle/arm64-translator.patch and research/rattle-core/stdlib-cache/prebuild.sh.
#   bash core-rattle/arm64/build.sh compiler     once: the port's compiler with compiler.patch, about 20 seconds
#   bash core-rattle/arm64/build.sh core OUT     the core
set -euo pipefail
W=$PWD
base=https://huggingface.co/buckets/miguelemosreverte/mr-pinpin-archive/resolve/rattle/3237c1496bb7566637d2bacf51c67d8c984d4e56
fork=31a6c67d5a6d033e9030105f54adb5ca9afe2735   # github.com/qubitpage/rattle-windows, 22 Dec 2026
case $1 in
compiler)
  curl -fsSL https://codeload.github.com/qubitpage/rattle-windows/tar.gz/$fork | (mkdir fork; tar xz --strip-components=1 -C fork)
  curl -fsSL $base/rattle-aarch64-linux.tar.gz | tar xz
  curl -fsSL $base/SHA256SUMS -o SHA256SUMS; mkdir bin; curl -fsSL $base/antt-aarch64-linux -o bin/antt; chmod +x bin/antt
  [ "$(sha256sum bin/antt | cut -d' ' -f1)" = "$(awk '$2 ~ /antt-aarch64-linux$/{print $1}' SHA256SUMS)" ]
  cd fork/rattle
  patch -p0 compiler/backend/arm64/src/lib.rt < "$W/deploy/rattle/arm64-translator.patch"
  patch -p0 < "$W/core-rattle/arm64/compiler.patch"
  (cd compiler/backend/arm64/asm && bash build.sh)
  PATH=$W/bin:$PATH bash -c 'set -eo pipefail; source bootstrap/steps.sh; generate_sources'
  mkdir "$W/kit"
  TARGET=aarch64-linux bash compiler/cli/windows/make.sh "$W/rattle-aarch64-linux/rattle" "$W/kit/rattle" ""
  cp -r "$W/rattle-aarch64-linux/library" "$W/kit/library"
  cat "$W/core-rattle/arm64/std.rt" >> "$W/kit/library/std/src/os/linux.rt"
  # The port translates no code that was built with -O3.
  sed 's/ -O3 / /' "$W/research/rattle-core/stdlib-cache/prebuild.sh" > "$W/prebuild.sh"; bash "$W/prebuild.sh" "$W/kit" "$W/std";;
core) SYS=arm64/sys.rt TARGET=aarch64-linux bash core-rattle/build.sh kit std "$2";;
*) exit 2;;
esac
