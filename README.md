# Zen’s Linux sandbox launcher in Rattle

Zen starts one Claude Code or Codex turn through Bubblewrap. The Rattle code
selects writable directories, prepares read restrictions and connects allowed
local ports to Unix sockets. It calls the C library to launch Bubblewrap.

**The write rule has not been formally proved for this implementation.**
The build uses `--unproved`. An earlier proof for a simplified policy does
not cover this launcher, the C library, Bubblewrap or the kernel.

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
