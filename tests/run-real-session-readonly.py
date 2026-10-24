#!/usr/bin/env python3
"""Compare native stock/Ro KCM reads using real Plasma services and temporary HOME.

Refuses an existing System Settings via the capture runner. No target Apply,
reset, defaults, profile changes, or authorization interactions are performed.
"""
import argparse
import hashlib
import itertools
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
report = {'source_base': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip(),
          'scope': 'real Plasma user bus and Wayland; temporary HOME; read-only native KCM captures',
          'files_sha256': {name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest() for name in
              ('tests/quality-observer.cpp', 'tests/quality-unsaved.h', 'tests/run-real-session-readonly.py',
               'scripts/review-native-visuals.py')},
          'observer_binary_sha256': hashlib.sha256(a.observer.read_bytes()).hexdigest(),
          'cases': [], 'not_verified': ['target settings save', 'Polkit approval/rejection', 'all controls/functions', 'full daily use']}
modules = ('kcm_mouse', 'kcm_pulseaudio', 'kcm_powerdevilprofilesconfig', 'kcm_notifications')
for skin, module in itertools.product(('stock', 'ro'), modules):
    case = out / f'{skin}-{module}'
    cmd = ['python3', str(ROOT / 'scripts/review-native-visuals.py'), '--real-session-read-only',
           '--stage', str(a.stage.resolve()), '--observer', str(a.observer.resolve()),
           '--scheme', str(a.scheme.resolve()), '--module', module, '--output', str(case)]
    if skin == 'ro': cmd += ['--loader', str(a.loader.resolve())]
    done = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=50)
    file = case / 'results.json'
    rows = json.loads(file.read_text()) if file.exists() else []
    passed = done.returncode == 0 and len(rows) == 1 and rows[0].get('session_kind') == 'real-read-only'
    if passed:
        passed = rows[0].get('real_session_guard', {}).get('systemsettings_pid_matches_own_child') is True
    if passed and module == 'kcm_mouse': passed = rows[0].get('mouse_input_device_count', 0) > 0
    if passed and module == 'kcm_powerdevilprofilesconfig': passed = rows[0].get('power_management_service_registered') is True
    report['cases'].append({'skin': skin, 'module': module, 'command': cmd, 'runner_exit': done.returncode,
                            'passed': passed, 'results': rows, 'stderr': done.stderr})
    (out / 'results.json').write_text(json.dumps(report, indent=2) + '\n')
    print(f'{skin} {module}: {"PASS" if passed else "FAIL / NOT VERIFIED"}', flush=True)
raise SystemExit(0 if all(case['passed'] for case in report['cases']) else 1)
