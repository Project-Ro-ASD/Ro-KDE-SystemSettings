#!/usr/bin/env python3
"""Check the actual native Fonts header at two font sizes and four scales.

Disposable profiles/private D-Bus; no KCM actions or privileged saves.
This is a focused text-fit check, not complete visual/accessibility acceptance.
"""
import argparse
import hashlib
import itertools
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
p = argparse.ArgumentParser(description=__doc__)
for name in ('stage', 'loader', 'observer', 'output'):
    p.add_argument('--' + name, type=Path, required=True)
p.add_argument('--keyboard', action='store_true', help='also test Tab, native dialog activation and Cancel')
a = p.parse_args()
out = a.output.resolve()
if not out.is_relative_to(ROOT / '.work') or out.exists():
    p.error('output must be a NEW directory under .work/')
out.mkdir(parents=True)
report = {'source_base': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip(),
          'scope': 'native Fonts read-only snapshots; temporary profile and private D-Bus',
          'files_sha256': {name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest() for name in
              ('overrides/qml/kcm_fonts/main.qml', 'tests/quality-observer.cpp',
               'tests/run-font-header-matrix.py', 'tests/quality-font-header.h', 'scripts/review-native-visuals.py')},
          'observer_sha256': hashlib.sha256(a.observer.read_bytes()).hexdigest(), 'cases': []}
report['loader_sha256'] = hashlib.sha256(a.loader.read_bytes()).hexdigest()
report['staged_fonts_qml_sha256'] = hashlib.sha256(
    (a.stage / 'usr/share/ro-kde-systemsettings/qml/kcm_fonts/main.qml').read_bytes()).hexdigest()
for theme, font, scale in itertools.product(('RoLight', 'RoDark'), (10, 16), ('1', '1.25', '1.5', '2')):
    case = out / f'{theme}-{font}-{scale}'
    cmd = ['python3', str(ROOT / 'scripts/review-native-visuals.py'), '--stage', str(a.stage.resolve()),
           '--loader', str(a.loader.resolve()), '--observer', str(a.observer.resolve()),
           '--scheme', f'/usr/share/color-schemes/{theme}.colors', '--font-size', str(font),
           '--scale', scale, '--output', str(case)]
    if a.keyboard: cmd += ['--font-header-keyboard']
    done = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=50)
    snapshot = case / '0/window.json'
    window = json.loads(snapshot.read_text()) if snapshot.exists() else {}
    headers = window.get('font_header', [])
    passed = done.returncode == 0 and len(headers) == 1 and window.get('application_font_point_size') == font
    if passed:
        h = headers[0]
        passed = (h['visible'] and not h['truncated'] and h['label_inside_pill']
                  and h['label_width'] + .5 >= h['label_implicit_width']
                  and h['label_height'] + .5 >= h['label_implicit_height']
                  and h['radius'] == 16 and h['pill_width'] >= 180 and h['pill_height'] >= 32)
        if font == 10:
            passed = passed and h['pill_width'] == 180 and h['pill_height'] == 32
        if a.keyboard: passed = passed and window.get('font_header_keyboard', {}).get('verified') is True
    report['cases'].append({'theme': theme, 'font': font, 'scale': scale, 'command': cmd,
                            'runner_exit': done.returncode, 'passed': passed, 'window': window,
                            'stderr': done.stderr,
                            'screenshot_sha256': hashlib.sha256((case / '0/window.png').read_bytes()).hexdigest()
                            if (case / '0/window.png').exists() else None})
    (out / 'results.json').write_text(json.dumps(report, indent=2, ensure_ascii=False) + '\n')
    print(f'{theme} {font}pt scale {scale}: {"PASS" if passed else "FAIL / NOT VERIFIED"}', flush=True)
raise SystemExit(0 if all(c['passed'] for c in report['cases']) else 1)
