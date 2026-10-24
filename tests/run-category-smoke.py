#!/usr/bin/env python3
"""Click each approved Ro top-level category in a fresh native KDE profile.

Only the temporary Fonts change is discarded. Target modules are opened, never
applied; module/service/device/Polkit functionality is separate acceptance.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
p = argparse.ArgumentParser(description=__doc__)
for name in ('stage', 'loader', 'observer', 'scheme', 'output'):
    p.add_argument('--' + name, type=Path, required=True)
a = p.parse_args()
out = a.output.resolve()
if not out.is_relative_to(ROOT / '.work') or out.exists():
    p.error('output must be a NEW directory under .work/')
out.mkdir(parents=True)
categories = ['Input & Output', 'Connected Devices', 'Networking', 'Appearance & Style',
              'Quick Settings', 'Apps & Windows', 'Workspace', 'Security & Privacy',
              'Language & Time', 'System']
report = {'source_base': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip(),
          'scope': 'native category opening after discarding a temporary Fonts change; private user D-Bus',
          'files_sha256': {name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest() for name in
              ('tests/quality-observer.cpp', 'tests/quality-unsaved.h', 'tests/run-category-smoke.py',
               'scripts/review-native-visuals.py', 'overrides/qml/systemsettings/CategoriesPage.qml')},
          'observer_binary_sha256': hashlib.sha256(a.observer.read_bytes()).hexdigest(),
          'cases': [], 'not_verified': ['target module save', 'Polkit', 'all child KCMs', 'real user D-Bus/session services']}
for index, category in enumerate(categories):
    case = out / str(index)
    cmd = ['python3', str(ROOT / 'scripts/review-native-visuals.py'),
           '--stage', str(a.stage.resolve()), '--loader', str(a.loader.resolve()),
           '--observer', str(a.observer.resolve()), '--scheme', str(a.scheme.resolve()),
           '--unsaved-route', 'category', '--unsaved-choice', 'discard',
           '--unsaved-target', category, '--unsaved-module-title', '*', '--output', str(case)]
    done = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=50)
    file = case / 'results.json'
    rows = json.loads(file.read_text()) if file.exists() else []
    passed = done.returncode == 0 and len(rows) == 1 and rows[0].get('verified') is True
    report['cases'].append({'category': category, 'command': cmd, 'runner_exit': done.returncode,
                            'passed': passed, 'results': rows, 'stderr': done.stderr})
    (out / 'results.json').write_text(json.dumps(report, indent=2) + '\n')
    print(f'{category}: {"PASS" if passed else "FAIL"}', flush=True)
raise SystemExit(0 if all(case['passed'] for case in report['cases']) else 1)
