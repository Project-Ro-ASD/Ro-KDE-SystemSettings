#!/usr/bin/env python3
"""Check installed KDE font policy for this test's original System Settings PID.

Authorization only: pkcheck never executes the font helper or a KCM save.
Default mode is noninteractive. Interactive use requires a human at the native
system dialog; no password is read, supplied, captured or logged by this tool.
This does not establish privileged KCM Apply/save acceptance.
"""
import argparse
import hashlib
import json
import os
import signal
from pathlib import Path
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
ACTION = 'org.kde.fontinst.manage'
OUTCOMES = {0: 'authorized', 1: 'not-authorized', 2: 'challenge-or-no-agent',
            3: 'cancelled', 126: 'invalid-options', 127: 'error'}
p = argparse.ArgumentParser(description=__doc__)
for name in ('stage', 'loader', 'observer', 'scheme', 'output'):
    p.add_argument('--' + name, type=Path, required=True)
p.add_argument('--interactive', action='store_true')
p.add_argument('--expect', choices=('authorized', 'not-authorized', 'cancelled'))
a = p.parse_args()
if a.interactive != bool(a.expect):
    p.error('interactive runs require an explicit expected human outcome')
out = a.output.resolve()
if not out.is_relative_to(ROOT / '.work') or out.exists():
    p.error('output must be a NEW directory under .work/')
out.mkdir(parents=True)

def dbus(method, service):
    return subprocess.check_output(['busctl', '--user', 'call', 'org.freedesktop.DBus',
        '/org/freedesktop/DBus', 'org.freedesktop.DBus', method, 's', service], text=True).strip()

def descendants(pid):
    try:
        children = [int(x) for x in Path(f'/proc/{pid}/task/{pid}/children').read_text().split()]
    except FileNotFoundError:
        return []
    return children + [d for child in children for d in descendants(child)]

def same_subject(pid, start):
    try: return Path(f'/proc/{pid}/stat').read_text().rsplit(')', 1)[1].split()[19] == start
    except FileNotFoundError: return False

cmd = ['python3', str(ROOT / 'scripts/review-native-visuals.py'), '--real-session-read-only',
       '--hold-open-seconds', '180' if a.interactive else '8', '--module', 'kcm_fonts',
       '--stage', str(a.stage.resolve()), '--loader', str(a.loader.resolve()),
       '--observer', str(a.observer.resolve()), '--scheme', str(a.scheme.resolve()),
       '--output', str(out / 'subject')]
report = {'action': ACTION, 'interactive': a.interactive, 'expected': a.expect,
          'scope': 'installed policy/agent authorization only for the original native test PID',
          'helper_executed': False, 'kcm_save_invoked': False, 'password_collected': False,
          'privileged_kcm_save': 'NOT VERIFIED', 'new_attestation': 'BLOCKED / NOT VERIFIED',
          'source_base': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip(),
          'files_sha256': {name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest() for name in
              ('scripts/review-native-polkit.py', 'scripts/review-native-visuals.py', 'tests/quality-observer.cpp')},
          'observer_binary_sha256': hashlib.sha256(a.observer.read_bytes()).hexdigest(),
          'installed_policy_sha256': hashlib.sha256(Path('/usr/share/polkit-1/actions/org.kde.fontinst.policy').read_bytes()).hexdigest(),
          'capture_command': cmd}
pid = None
start = None
with (out / 'capture.log').open('w') as log:
    process = subprocess.Popen(cmd, cwd=ROOT, stdout=log, stderr=log)
    try:
        for _ in range(40):
            if process.poll() is not None: raise RuntimeError('Native capture ended before subject acquisition')
            if dbus('NameHasOwner', 'org.kde.systemsettings') == 'b true':
                candidate = int(dbus('GetConnectionUnixProcessID', 'org.kde.systemsettings').split()[1])
                if candidate in descendants(process.pid):
                    pid = candidate
                    break
            time.sleep(.05)
        if pid is None: raise RuntimeError('Own native PID did not acquire System Settings bus name')
        start = Path(f'/proc/{pid}/stat').read_text().rsplit(')', 1)[1].split()[19]
        uid = next(line.split()[1] for line in Path(f'/proc/{pid}/status').read_text().splitlines() if line.startswith('Uid:'))
        if int(uid) != os.getuid(): raise RuntimeError('Unexpected subject UID')
        if Path(f'/proc/{pid}/exe').resolve() != Path('/usr/bin/systemsettings').resolve():
            raise RuntimeError('Unexpected subject executable')
        for _ in range(50):
            if (out / 'subject/0/window.json').exists(): break
            if process.poll() is not None: raise RuntimeError('Native subject ended before rendering')
            time.sleep(.1)
        else: raise RuntimeError('Native read-only window was not rendered')
        report['subject'] = {'pid': pid, 'start_time_ticks': start, 'uid': int(uid), 'bus_pid_matches_own_child': True}
        check = ['pkcheck', '--action-id', ACTION, '--process', f'{pid},{start},{uid}']
        if a.interactive: check += ['--allow-user-interaction']
        report['policy_check_command'] = check
        done = subprocess.run(check, capture_output=True, text=True, timeout=160 if a.interactive else 10)
        report.update(returncode=done.returncode, outcome=OUTCOMES.get(done.returncode, 'unknown'),
                      stdout=done.stdout, stderr=done.stderr)
        if done.returncode == 2 and 'requires authentication' in done.stderr:
            report['outcome'] = 'authentication-required'
        report['expected_outcome_matched'] = report['outcome'] == a.expect if a.interactive else None
    except (RuntimeError, subprocess.SubprocessError, OSError) as exc:
        report['error'] = repr(exc)
    finally:
        try:
            if pid and start and same_subject(pid, start) and dbus('NameHasOwner', 'org.kde.systemsettings') == 'b true':
                owner = int(dbus('GetConnectionUnixProcessID', 'org.kde.systemsettings').split()[1])
                if owner == pid:
                    closed = subprocess.run(['busctl', '--user', 'call', 'org.kde.systemsettings', '/MainApplication',
                        'org.qtproject.Qt.QApplication', 'closeAllWindows'], capture_output=True, text=True)
                    report['own_window_close_requested'] = closed.returncode == 0
        except (subprocess.SubprocessError, OSError) as exc:
            report['close_request_error'] = repr(exc)
        try: report['capture_exit'] = process.wait(timeout=20)
        except subprocess.TimeoutExpired:
            if pid and start and same_subject(pid, start):
                os.kill(pid, signal.SIGTERM)
                report['own_subject_terminated_after_timeout'] = True
            process.terminate()
            process.wait(timeout=5)
            report['capture_cleanup_timeout'] = True
(out / 'results.json').write_text(json.dumps(report, indent=2) + '\n')
print(json.dumps(report, indent=2))
good = not report.get('error') and report.get('capture_exit') == 0
good = good and (report.get('expected_outcome_matched') if a.interactive else report.get('returncode') in (0, 1, 2, 3))
raise SystemExit(0 if good else 1)
