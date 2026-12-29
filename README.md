# Zen’s Linux sandbox launcher in Rattle

Zen starts one Claude Code or Codex turn through Bubblewrap. The Rattle code
selects writable directories, prepares read restrictions and connects allowed
local ports to Unix sockets. It calls the C library to launch Bubblewrap.

## What is proved, and what isn't

**Proved** (29 December 2026, with Rattle's own prover on x86-64 Linux): the folder rules in
[`core-rattle/rules/`](core-rattle/rules). For every folder and every path, Rattle proves that

- `inside` answers exactly what the specification [`rules/specs/Lib.antt`](core-rattle/rules/specs/Lib.antt) says: a path lies
  in a folder when it starts with the folder's bytes and then ends or goes on with a slash, so `/srv/one-more` is not in `/srv/one`;
- no path lies in two folders that `apart` lets pass, so an agent's workspace, scratch and config folders can never overlap;
- both functions always finish, without a crash.

The launcher ([`src/grant.rt`](core-rattle/src/grant.rt)) starts no agent unless those three folders are apart by this
rule. Four deliberate mistakes put into the rules were each refused by the prover.

**Not proved:**

- the rest of the launcher, which builds with `--unproved`;
- that the paths given to the rules are the real, resolved paths on disk;
- the C library call (`execv`) that starts Bubblewrap, and Bubblewrap and the Linux kernel themselves;
- the finished executable: it links the C library, so no Rattle verdict covers the file.

Those parts are covered by tests, listed at the end, not by proof.

## Check the proof

On x86-64 Linux, with the kit below and a checkout of `github.com/anthropics/rattle` at the kit's revision (SOURCE):

```bash
python3 core-rattle/call-table.py "$SOURCE"
bash core-rattle/prove.sh "$KIT" "$SOURCE" ./proof-work      # about 3 minutes the first time, then seconds
```

## arm64 Linux, and Macs

On an Apple silicon Mac the core runs inside the Mac's small Linux machine, since the sandbox is a Linux feature. The
unofficial arm64 port of Rattle can't link the C library, so [`core-rattle/arm64/compiler.patch`](core-rattle/arm64/compiler.patch)
gives its compiler the four Linux calls needed to start a program (signal action, fork, execve, wait), declared in
[`arm64/sys.rt`](core-rattle/arm64/sys.rt). Everything else is the same source as on x86-64.

Ready-built, with checksums: [zen-core-arm64 on Hugging Face](https://huggingface.co/buckets/miguelemosreverte/mr-pinpin-archive/tree/rattle/3237c1496bb7566637d2bacf51c67d8c984d4e56/zen-core-arm64)
(`zen-core-rattle-aarch64`, and the patched compiler `rattle-aarch64-linux-processes`). To build it yourself on arm64 Linux:

```bash
bash core-rattle/arm64/build.sh compiler      # the port's compiler with the patch, about 20 seconds
bash core-rattle/arm64/build.sh core ./zen-core
```

On 29 December 2026 the Mac mini and MacBook Air each passed 224 isolation checks
and the network check in their Linux VMs. The isolation checks use
[`arm64/check.sh`](core-rattle/arm64/check.sh) with Zen's private test harness.

After an image upgrade on the **Mac mini**, Zen launched a real Codex turn in a
disposable workspace. Codex wrote the correct sum of 317 and 112 to a file.
The running core's SHA-256 matched the published `zen-core-rattle-aarch64` binary.
The MacBook Air checks did not include a live agent turn.

The folder proof covers shared source checked on x86-64. The arm64 port has
no prover, and the compiled arm64 executable has no formal proof.

## Build on x86-64 Linux

Use a machine with AVX2, Bash, GNU coreutils and a C toolchain. Download
`rattle-x86_64-linux.tar.gz` from the [compiler kits](https://huggingface.co/buckets/miguelemosreverte/mr-pinpin-archive/tree/rattle/3237c1496bb7566637d2bacf51c67d8c984d4e56)
and verify it against [SHA256SUMS](https://huggingface.co/buckets/miguelemosreverte/mr-pinpin-archive/resolve/rattle/3237c1496bb7566637d2bacf51c67d8c984d4e56/SHA256SUMS).
Set KIT to the extracted folder containing `rattle` and `library/`.

```bash
bash research/rattle-core/stdlib-cache/prebuild.sh "$KIT" ./std
bash core-rattle/build.sh "$KIT" ./std ./zen-core -O3
```

## Run the network check

Use a disposable Linux environment with Python 3, Bubblewrap, util-linux and
user namespaces enabled. The check uses an empty configuration directory.
It needs no provider account.

```bash
work=$(mktemp -d)
mkdir "$work/config"
python3 core-rattle/tests/doors.py ./zen-core "$work" "$work/config"
```

For integration, see the command line in [main.rt](core-rattle/src/main.rt).
Read limits, sign-in hiding and network isolation each require an explicit
flag. The calling service supplies the provider gateway and the approved sockets.
This repository contains the launcher alone.

## What Zen checked on 29 December 2026

On x86-64 Linux, Zen recorded 28 checks across four configurations for each
of two CLI environments (224 passes). The launcher matched the Rust launcher's
Bubblewrap arguments in ten configurations. Real Claude Code and Codex turns
wrote inside the workspace and were refused an outside write and a sign-in
file read. Those integration checks use Zen’s private environment. The included
network check tests 20 parallel connections carrying 3 MB each way, exit codes
and signal handling.

[Apache License 2.0](LICENSE)
