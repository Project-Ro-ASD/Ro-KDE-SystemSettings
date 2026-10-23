#!/usr/bin/env python3
"""Destructive tests permitted ONLY inside a disposable Fedora container."""
import hashlib
import json
from pathlib import Path
import subprocess
import argparse
import os

root = Path(__file__).resolve().parents[1]
if not Path('/run/.containerenv').exists() and not Path('/.dockerenv').exists():
    raise SystemExit('Disposable container required; never run on the workstation')
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--output', type=Path, default=root / '.work/ro-quality/container-transactions')
parser.add_argument('--skip-build', action='store_true', help='use existing local test RPM; still run package transactions')
args = parser.parse_args()
out = args.output.resolve()
if not out.is_relative_to(root / '.work'):
    parser.error('output must be inside .work/')
out.mkdir(parents=True, exist_ok=False)
records = []


def run(*args):
    result = subprocess.run(args, cwd=root, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    records.append(dict(command=list(args), returncode=result.returncode, output=result.stdout))
    (out / 'commands.json').write_text(json.dumps(records, indent=2) + '\n')
    if result.returncode:
        raise SystemExit(result.stdout)
    return result.stdout


binary = Path('/usr/bin/systemsettings')
before = hashlib.sha256(binary.read_bytes()).hexdigest()
if not args.skip_build:
    run('bash', 'tests/test-build-rpm.sh')
topdir = Path(os.environ.get('RPMBUILD_TOPDIR', str(root / '.work/ro-quality/container-rpmbuild')))
rpm = next((topdir / 'RPMS/x86_64').glob('ro-kde-systemsettings-*.rpm'))
run('bash', 'tests/test-smoke.sh', str(rpm))
run('bash', 'tests/test-file-conflicts.sh', str(rpm))
run('dnf', '--disablerepo=*', 'install', '-y', str(rpm))
run('rpm', '-V', 'plasma-systemsettings')
run('dnf', '--disablerepo=*', 'reinstall', '-y', str(rpm))
run('rpm', '-V', 'ro-kde-systemsettings')
skin = Path('/usr/share/ro-kde-systemsettings/overrides.rcc')
skin_hash = hashlib.sha256(skin.read_bytes()).hexdigest()
# A real Fedora package replacement must not acquire the separately owned files.
stock = root / '.work/native-prototype/downloads/plasma-systemsettings-6.7.5-1.fc44.x86_64.rpm'
older = root / '.work/native-prototype/rpmbuild-final-664/RPMS/x86_64/plasma-systemsettings-6.6.4-1.fc44.roasdproto1.x86_64.rpm'
# Transaction coverage only: this does not emulate the historical KF/Qt stack.
run('dnf', '--disablerepo=*', 'downgrade', '-y', str(older))
run('rpm', '-q', 'plasma-systemsettings')
run('dnf', '--disablerepo=*', 'upgrade', '-y', str(stock))
run('rpm', '-q', 'plasma-systemsettings')
run('dnf', '--disablerepo=*', 'reinstall', '-y', str(stock))
run('rpm', '-qf', '/usr/bin/systemsettings', str(skin))
assert hashlib.sha256(skin.read_bytes()).hexdigest() == skin_hash
run('rpm', '-V', 'plasma-systemsettings', 'ro-kde-systemsettings')
run('bash', 'tests/test-upgrade-remove.sh')
run('rpm', '-V', 'plasma-systemsettings')
after = hashlib.sha256(binary.read_bytes()).hexdigest()
assert before == after
(out / 'summary.json').write_text(json.dumps({
    'install_reinstall_remove': 'PASS', 'fedora_binary_unchanged': before == after,
    'fedora_binary_sha256': after, 'separate_ro_resource_survived_fedora_reinstall': True,
    'fedora_version_upgrade': 'PASS: patched 6.6.4 replaced by Fedora stock 6.7.5',
    'historical_full_runtime_stack': 'NOT VERIFIED: transaction test uses current container libraries',
    'visual_persistence_after_update': 'NOT VERIFIED: file retention is not UI activation',
    'production_release': False,
}, indent=2) + '\n')
print('isolated RPM transaction suite PASS')
