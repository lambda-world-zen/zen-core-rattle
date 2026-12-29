"""python3 call-table.py SOURCE: writes the logic's table of system calls to SOURCE/rattle/logic/linux/table/src.

What upstream's logic/linux/table/call_table.bzl does under Bazel, from the model of x86 in SOURCE/x86-model.
Each file has to have the sum that model.lock gives."""
import hashlib, re, sys
from pathlib import Path

source = Path(sys.argv[1]); table = source / 'rattle/logic/linux/table'; out = table / 'src'
NAME, children = 'RattleCallTable', {}

def without_license(text):
    if text.startswith('-- Copyright '):
        lines = text.split('\n')
        for at, line in enumerate(lines):
            if line.startswith(('-- SPDX-License-Identifier: ', '-- Modified by ')): return '\n'.join(lines[at + 1:])
            if not line.startswith('--'): break
    return text

def renamed(text):
    for theirs in ['X86', 'X86User']:
        parts = text.split(theirs + '.')
        done = [parts[0]]
        for before, after in zip(parts, parts[1:]):
            is_path = after[:1].isupper() and not (before[-1:].isalnum() or before.endswith('_'))
            done.append((NAME if is_path else theirs) + '.' + after)
        text = ''.join(done)
    return text

for line in (table / 'model.lock').read_text().splitlines():
    total, _, path = line.partition('  ')
    text = without_license((source / 'x86-model' / path).read_text())
    if hashlib.sha256(text.encode()).hexdigest() != total: sys.exit(f'{path} differs from model.lock')
    module = path.split('/', 3)[3]
    (out / module).parent.mkdir(parents=True, exist_ok=True)
    (out / module).write_text(renamed(text))
    parent = 'src'
    for part in module.removesuffix('.antt').split('/'):
        children.setdefault(parent, {})[f'pub mod {part}\n'] = None
        parent += '/' + part
for parent, lines in children.items():
    if not (table / (parent + '.antt')).exists(): (table / parent / 'Lib.antt').write_text(''.join(lines))
print(sum(1 for _ in out.rglob('*.antt')), 'files')
