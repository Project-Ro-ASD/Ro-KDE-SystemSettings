#!/usr/bin/env python3
"""Run real native Fonts unsaved-change cases in disposable Wayland profiles.

Requires a prebuilt test observer and review-only staged Ro payload/loader.
No package installation; this does not establish real-session/Polkit acceptance.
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
p.add_argument('--routes', nargs='+', choices=('close', 'search', 'category', 'history'), default=['close', 'search', 'category', 'history'])
p.add_argument('--category-family', choices=('applications', 'network'), default='applications')
a = p.parse_args()
out = a.output.resolve()
if not out.is_relative_to(ROOT / '.work') or out.exists():
    p.error('output must be a NEW directory under .work/')
out.mkdir(parents=True)

def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()

report = {
    'source_base': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip(),
    'scope': 'Wayland; private D-Bus; temporary HOME; original KDE binary and Fonts backend',
    'category_family': a.category_family,
    'files_sha256': {name: sha(ROOT / name) for name in (
        'tests/quality-observer.cpp', 'tests/quality-unsaved.h',
        'tests/run-unsaved-matrix.py', 'scripts/review-native-visuals.py',
        'overrides/qml/systemsettings/SideBarItem.qml',
        'overrides/qml/systemsettings/CategoriesPage.qml',
        'overrides/metadata/categories/settings-applications.desktop',
        'overrides/metadata/categories/settings-network.desktop')},
    'observer_binary_sha256': sha(a.observer),
    'review_loader_sha256': sha(a.loader),
    'packages': subprocess.check_output(['rpm', '-q', 'plasma-systemsettings', 'plasma-pa',
        'pulseaudio-qt-qt6', 'qt6-qtbase', 'qt6-qtdeclarative'], text=True).splitlines(),
    'cases': [],
    'not_verified': ['real-session services/hardware', 'Polkit', 'all category paths',
        'all KCMs', 'all scale/theme combinations', 'new release attestation'],
}
for skin, route in itertools.product(('stock', 'ro'), a.routes):
    if route == 'history' and skin == 'stock':
        continue  # Custom Ro Back/Forward controls have no stock equivalent.
    for choice, activation in itertools.product(
            ('retain',) if route == 'history' else ('cancel', 'discard', 'apply'),
            ('pointer', 'keyboard') if route in ('search', 'category') else ('pointer',)):
        name = f'{skin}-{route}-{choice}-{activation}'
        cmd = ['python3', str(ROOT / 'scripts/review-native-visuals.py'),
               '--stage', str(a.stage.resolve()), '--observer', str(a.observer.resolve()),
               '--scheme', str(a.scheme.resolve()), '--output', str(out / name),
               '--unsaved-route', route, '--unsaved-choice', choice,
               '--unsaved-activation', activation]
        if skin == 'ro':
            cmd += ['--loader', str(a.loader.resolve())]
        if route == 'category' and a.category_family == 'network':
            cmd += ['--unsaved-target', 'Networking' if skin == 'ro' else 'Wi-Fi & Internet',
                    '--unsaved-module-title', 'Wi-Fi & Networking']
        done = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=50)
        result_path = out / name / 'results.json'
        rows = json.loads(result_path.read_text()) if result_path.exists() else []
        passed = done.returncode == 0 and len(rows) == 1 and rows[0].get('verified') is True
        report['cases'].append({'name': name, 'command': cmd, 'runner_exit': done.returncode,
                                'passed': passed, 'results': rows, 'stderr': done.stderr})
        # Persist after every case, including failures.
        (out / 'results.json').write_text(json.dumps(report, indent=2) + '\n')
        print(f'{name}: {"PASS" if passed else "FAIL"}', flush=True)
raise SystemExit(0 if all(case['passed'] for case in report['cases']) else 1)
