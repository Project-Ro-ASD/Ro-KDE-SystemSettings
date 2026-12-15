#!/usr/bin/env python3
"""Parse workflows and reject missing producer gates and version drift."""
from pathlib import Path
import re
import subprocess
import yaml

root = Path(__file__).resolve().parents[1]
version = (root / 'VERSION').read_text().strip()
assert re.fullmatch(r'\d+\.\d+\.\d+', version)
spec = (root / 'packaging/fedora/ro-kde-systemsettings.spec').read_text()
assert re.search(r'^Version:\s+' + re.escape(version) + r'$', spec, re.M)
assert f'VERSION {version} LANGUAGES' in (root / 'CMakeLists.txt').read_text()
for file in sorted((root / '.github/workflows').glob('*.yml')):
    workflow = yaml.safe_load(file.read_text())
    assert 'on' in workflow, file
    assert workflow['jobs'], file
    for job in workflow['jobs'].values():
        steps = job.get('steps', [])
        if job.get('container'):
            checkout = next(i for i, step in enumerate(steps) if step.get('uses', '').startswith('actions/checkout@'))
            git_install = next(i for i, step in enumerate(steps) if 'dnf install -y git' in step.get('run', ''))
            assert git_install < checkout, 'Install Git before checkout; archive fallback has no .git'
        for step in steps:
            assert not step.get('continue-on-error'), step
            if 'run' in step:
                result = subprocess.run(['bash', '-n'], input=step['run'], text=True)
                assert result.returncode == 0, step
    text = file.read_text()
    gates = {
        'ci.yml': ('tests/build-plasma-systemsettings.sh', 'tests/test-build-rpm.sh', 'tests/test-bundle.sh',
                   'tests/run-fedora44.sh', 'tests/test-skin-runtime.sh'),
        'release.yml': ('tests/build-plasma-systemsettings.sh', 'tests/test-build-rpm.sh', 'tests/test-bundle.sh',
                        'tests/run-fedora44.sh', 'tests/test-skin-runtime.sh'),
        'release-plasma-systemsettings.yml': ('tests/build-plasma-systemsettings.sh', 'tests/test-skin-runtime.sh',
                                              'actions/attest@'),
        'fedora-watch.yml': ('scripts/fedora-watch.py',),
    }
    assert file.name in gates, f'unknown workflow {file.name}: add its gates to tests/test-contract.py'
    for gate in gates[file.name]:
        assert gate in text, (file, gate)
    assert 'advisory' not in text
release = yaml.safe_load((root / '.github/workflows/release.yml').read_text())
for name in ('attest-dry-run', 'release'):
    verification = [s['run'] for s in release['jobs'][name]['steps']
                    if 'gh attestation verify' in s.get('run', '')]
    assert verification and all('--source-digest "$GITHUB_SHA"' in s for s in verification)
# Architecture guard: System Settings is extended only through public KCM and
# category extension points. Symbol interposition, wrappers and file overrides
# of Fedora's System Settings must not come back.
tracked = subprocess.check_output(['git', '-C', str(root), 'ls-files'], text=True).split()
# The Ro screens reach System Settings only through the skin hook (public
# QQmlEngine URL interceptor) compiled into Ro-ASD's plasma-systemsettings.
sources = [root / f for f in tracked
           if f.startswith(('kcm/', 'hook/', 'overrides/', 'patches/', 'packaging/', 'scripts/', 'CMakeLists.txt'))
           and not f.endswith(('.po', '.png', '.svg'))]
for path in sources:
    text = path.read_text(errors='replace')
    for forbidden in ('LD_PRELOAD', 'RTLD_NEXT', 'dlsym(', '__attribute__((constructor))', 'registerResource('):
        assert forbidden not in text, (path, forbidden)
assert not any(f.startswith('bin/') for f in tracked), 'no launcher wrapper around System Settings'
assert '%{_bindir}' not in spec and '/usr/bin/' not in spec, 'package must not ship executables'
patch = (root / 'patches/systemsettings/0001-ro-skin-hook.patch').read_text()
changed = [l for l in patch.splitlines() if l[:1] in '+-' and not l.startswith(('+++', '---'))]
assert len(changed) <= 20, f'keep the upstream patch minimal ({len(changed)} changed lines)'
print('Workflow YAML, shell syntax, producer gates and version consistency passed')
