#!/usr/bin/env python3
"""Source applicability only; deliberately NOT a Fedora runtime/update PASS."""
import argparse
import json
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
p = argparse.ArgumentParser(description=__doc__)
p.add_argument('--output', type=Path)
a = p.parse_args()
results = []
upstream = root / '.work/upstream/systemsettings'
for tag in ('v6.5.6', 'v6.6.4', 'v6.6.5', 'v6.7.5', 'v6.8.1'):
    record = {'tag': tag, 'runtime': 'NOT VERIFIED', 'fedora_transaction': 'NOT VERIFIED'}
    try:
        commit = subprocess.check_output(['git', '-C', str(upstream), 'rev-parse', tag + '^{commit}'], text=True).strip()
        source = subprocess.check_output(['git', '-C', str(upstream), 'show', f'{tag}:app/SidebarMode.cpp'])
        with tempfile.TemporaryDirectory() as directory:
            file = Path(directory) / 'app/SidebarMode.cpp'
            file.parent.mkdir()
            file.write_bytes(source)
            run = subprocess.run(['patch', '--dry-run', '--fuzz=0', '-p1', '-i',
                                  str(root / 'prototypes/native-bridge/sidebar-selector.patch')],
                                 cwd=directory, text=True, capture_output=True)
            record.update(commit=commit, patch_applies=run.returncode == 0, output=run.stdout + run.stderr)
    except subprocess.CalledProcessError as exc:
        record.update(patch_applies=False, output=str(exc))
    results.append(record)
text = json.dumps(results, indent=2) + '\n'
if a.output:
    a.output.write_text(text)
print(text)
raise SystemExit(0 if all(r['patch_applies'] for r in results) else 1)
