#!/usr/bin/env python3
"""Capture native KDE + optional legacy Ro visuals in a disposable user config.

No package installation, global environment, or user setting changes. Requires
the host Wayland socket, bwrap, dbus-run-session and tests/quality-observer.cpp.
The legacy interposer is for review ONLY, never a production architecture.
"""
import argparse
import json
import os
from pathlib import Path
import subprocess
import time
import signal

root = Path(__file__).resolve().parents[1]
p = argparse.ArgumentParser(description=__doc__)
p.add_argument('--stage', type=Path, required=True)
p.add_argument('--loader', type=Path)
p.add_argument('--observer', type=Path)
p.add_argument('--measure', action='store_true', help='uninstrumented native PID memory and idle CPU; no screenshots')
p.add_argument('--actions', action='store_true', help='test native Fonts save/reset/defaults and 100 navigation transitions in temporary HOME')
p.add_argument('--font-header-keyboard', action='store_true', help='Tab/focus and native font-dialog open/cancel only; temporary profile')
p.add_argument('--desktop-style-probe', action='store_true', help='inspect desktop control resource identity in the original native engine')
p.add_argument('--unsaved-route', choices=('close', 'search', 'category', 'history'), help='exercise native unsaved-changes resolution in temporary HOME')
p.add_argument('--unsaved-choice', choices=('apply', 'discard', 'cancel', 'retain'))
p.add_argument('--unsaved-activation', choices=('pointer', 'keyboard'), default='pointer')
p.add_argument('--unsaved-target', help='override the category label for a focused native KCM test')
p.add_argument('--unsaved-module-title', help='expected native module title with --unsaved-target')
p.add_argument('--cycles', type=int, default=100)
p.add_argument('--scheme', type=Path, required=True)
p.add_argument('--output', type=Path, required=True)
p.add_argument('--scale', default='1')
p.add_argument('--font-size', type=int, help='temporary KDE general font point size')
p.add_argument('--module', default='kcm_fonts')
p.add_argument('--binary', type=Path, default=Path('/usr/bin/systemsettings'))
p.add_argument('--native-shell', action='store_true', help='partial selector prototype only, without legacy interposition')
p.add_argument('--real-session-read-only', action='store_true', help='read-only allowed KCMs on the real Plasma user bus; refuses an existing System Settings instance')
p.add_argument('--hold-open-seconds', type=int, default=0, help='keep a read-only real-session test window open, at most 180 seconds')
p.add_argument('--runs', type=int, default=1)
a = p.parse_args()
if not a.measure and not a.observer:
    p.error('--observer is required for screenshots')
if a.native_shell and a.loader:
    p.error('native prototype must be tested WITHOUT the legacy loader')
if a.measure and a.actions:
    p.error('measurement and instrumented actions must be separate runs')
if a.font_header_keyboard and (a.measure or a.actions or a.unsaved_route
        or a.real_session_read_only or a.native_shell or a.module != 'kcm_fonts'):
    p.error('font-header keyboard test requires the isolated native Fonts capture only')
if a.desktop_style_probe and (a.measure or a.actions or a.unsaved_route or a.font_header_keyboard or not a.loader):
    p.error('desktop style probe requires an isolated Ro read-only snapshot')
if bool(a.unsaved_route) != bool(a.unsaved_choice):
    p.error('--unsaved-route and --unsaved-choice must be used together')
if a.unsaved_route and (a.measure or a.actions or a.module != 'kcm_fonts'):
    p.error('unsaved tests require kcm_fonts and cannot combine actions or measurement')
if a.unsaved_route and ((a.unsaved_route == 'history') != (a.unsaved_choice == 'retain')):
    p.error('history requires retain; other routes require apply/discard/cancel')
if a.unsaved_route == 'history' and not a.loader:
    p.error('history tests the Ro Back/Forward controls and requires the review loader')
if bool(a.unsaved_target) != bool(a.unsaved_module_title) or (a.unsaved_target and a.unsaved_route != 'category'):
    p.error('category target and module title must be supplied together for category tests')
if not 1 <= a.cycles <= 100 or a.runs < 1:
    p.error('cycles must be 1..100 and runs must be positive')
if a.real_session_read_only and (a.measure or a.actions or a.unsaved_route or a.native_shell
        or a.binary.resolve() != Path('/usr/bin/systemsettings').resolve()
        or a.module not in {'kcm_fonts', 'kcm_mouse', 'kcm_pulseaudio', 'kcm_notifications', 'kcm_powerdevilprofilesconfig'}):
    p.error('real-session mode allows only listed native read-only KCM captures; no actions, saves or alternate binary')
if not 0 <= a.hold_open_seconds <= 180 or (a.hold_open_seconds and not a.real_session_read_only):
    p.error('hold-open is only for a real read-only session, 0..180 seconds')

def bus_call(method, service):
    return subprocess.check_output(['busctl', '--user', 'call', 'org.freedesktop.DBus',
        '/org/freedesktop/DBus', 'org.freedesktop.DBus', method, 's', service], text=True).strip()

def check_real_session():
    if bus_call('NameHasOwner', 'org.kde.KWin') != 'b true':
        p.error('real Plasma KWin service is not available')
    if bus_call('NameHasOwner', 'org.kde.systemsettings') != 'b false':
        p.error('an existing System Settings owns the real user bus; it will not be activated or replaced')

def descendants(pid):
    try:
        children = [int(n) for n in Path(f'/proc/{pid}/task/{pid}/children').read_text().split()]
    except FileNotFoundError:
        return []
    return children + [d for c in children for d in descendants(c)]

if a.real_session_read_only:
    check_real_session()
out = a.output.resolve()
if not out.is_relative_to(root / '.work') or out.exists():
    p.error('output must be a NEW directory under .work/')
out.mkdir(parents=True)
samples = []
for run in range(a.runs):
    if a.real_session_read_only:
        check_real_session()
    case = out / str(run)
    case.mkdir()
    home = case / 'home'
    config = home / '.config'
    config.mkdir(parents=True)
    # Load complete KDE color roles without applying the global desktop theme.
    text = a.scheme.read_text()
    if a.font_size:
        text += f'\n[General]\nfont=Noto Sans,{a.font_size},-1,5,400,0,0,0,0,0,0,0,0,0,0,1,Regular\n'
    (config / 'kdeglobals').write_text(text + '\n[KDE]\nwidgetStyle=Breeze\n')
    runtime = os.environ['XDG_RUNTIME_DIR']
    args = ([] if a.real_session_read_only else ['dbus-run-session', '--']) + ['bwrap', '--ro-bind', '/', '/',
            '--dev-bind', '/dev', '/dev',
            '--bind', '/tmp', '/tmp', '--bind', runtime, runtime,
            '--bind', str(home), str(Path.home()), '--bind', str(root), str(root),
            '--overlay-src', '/usr/share', '--overlay-src', str(a.stage.resolve() / 'usr/share'),
            '--ro-overlay', '/usr/share']
    env = os.environ.copy()
    for key in list(env):
        if key.startswith(('RO_NATIVE_TEST_', 'QML_', 'RO_SYSTEMSETTINGS_', 'RO_REVIEW_')) or key == 'LD_PRELOAD':
            env.pop(key, None)
    env.update(HOME=str(Path.home()), XDG_CONFIG_HOME=str(Path.home() / '.config'),
               XDG_DATA_HOME=str(Path.home() / '.local/share'), XDG_CACHE_HOME=str(Path.home() / '.cache'),
               QT_QPA_PLATFORM='wayland', QT_QPA_PLATFORMTHEME='kde', QT_SCALE_FACTOR=a.scale,
               QT_LOGGING_RULES='*.debug=false;*.info=false', RO_REVIEW_OUTPUT=str(case / 'window'))
    env['RO_REVIEW_SESSION_KIND'] = 'real-read-only' if a.real_session_read_only else 'private'
    if a.hold_open_seconds:
        env['RO_REVIEW_HOLD_OPEN_SECONDS'] = str(a.hold_open_seconds)
    if a.actions:
        env['RO_REVIEW_ACTIONS'] = '1'
        env['RO_REVIEW_CYCLES'] = str(a.cycles)
    if a.font_header_keyboard:
        env['RO_REVIEW_FONT_HEADER_KEYBOARD'] = '1'
    if a.desktop_style_probe:
        env['RO_REVIEW_DESKTOP_STYLE_PROBE'] = '1'
    if a.unsaved_route:
        env['RO_REVIEW_UNSAVED_ROUTE'] = a.unsaved_route
        env['RO_REVIEW_UNSAVED_CHOICE'] = a.unsaved_choice
        env['RO_REVIEW_UNSAVED_ACTIVATION'] = a.unsaved_activation
        if a.unsaved_target:
            env['RO_REVIEW_UNSAVED_TARGET'] = a.unsaved_target
            env['RO_REVIEW_UNSAVED_MODULE_TITLE'] = a.unsaved_module_title
    if a.native_shell:
        env['RO_SYSTEMSETTINGS_SKIN'] = '1'
        env['QML_IMPORT_PATH'] = str(a.stage.resolve() / 'usr/lib64/ro-kde-systemsettings/qml')
    preload = str(a.observer.resolve()) if a.observer and not a.measure else ''
    if a.loader:
        preload = ':'.join(filter(None, (str(a.loader.resolve()), preload)))
        args += ['--setenv', 'RO_SYSTEMSETTINGS_DATA_DIR', '/usr/share/ro-kde-systemsettings',
                 '--setenv', 'RO_SYSTEMSETTINGS_QML_DIR', str(a.stage.resolve() / 'usr/lib64/ro-kde-systemsettings/qml'),
                 '--setenv', 'XDG_DATA_DIRS', '/usr/share/ro-kde-systemsettings:/usr/local/share:/usr/share']
    if preload:
        args += ['--setenv', 'LD_PRELOAD', preload]
    args += ['--', str(a.binary.resolve())]
    if a.loader:
        args += ['-stylesheet', '/usr/share/ro-kde-systemsettings/tabs.qss']
    args += [a.module]
    start = time.monotonic()
    with (case / 'session.log').open('w') as log:
        process = subprocess.Popen(args, env=env, stdout=log, stderr=log)
        metrics = {}
        try:
            if a.real_session_read_only:
                time.sleep(1)
                owned = int(bus_call('GetConnectionUnixProcessID', 'org.kde.systemsettings').split()[1])
                if owned not in [process.pid] + descendants(process.pid):
                    raise RuntimeError('System Settings bus owner is not this test process')
                metrics['real_session_guard'] = {'kwin_present': True, 'systemsettings_pid_matches_own_child': True}
            if a.measure:
                time.sleep(2)
                pid = next(pid for pid in descendants(process.pid)
                           if Path(f'/proc/{pid}/comm').read_text().strip() == 'systemsettings')
                def sample():
                    values = {}
                    for line in Path(f'/proc/{pid}/smaps_rollup').read_text().splitlines():
                        if line.startswith(('Rss:', 'Pss:')):
                            key, value, _ = line.split()
                            values[key[:-1] + '_KiB'] = int(value)
                    fields = Path(f'/proc/{pid}/stat').read_text().split()
                    values['cpu_ticks'] = int(fields[13]) + int(fields[14])
                    values['monotonic'] = time.monotonic()
                    return values
                first = sample()
                time.sleep(2)
                last = sample()
                metrics = {'native_pid': pid, 'samples': [first, last],
                           'idle_cpu_seconds': (last['cpu_ticks'] - first['cpu_ticks']) / os.sysconf('SC_CLK_TCK'),
                           'measured_process_includes_observer': False}
                # This PID is a descendant of this run's own dbus-run-session.
                os.kill(pid, signal.SIGTERM)
            code = process.wait(timeout=a.hold_open_seconds + 30 if a.hold_open_seconds else (90 if a.actions else 30))
        except subprocess.TimeoutExpired:
            process.terminate()
            process.wait(timeout=5)
            code = 124
        except (StopIteration, FileNotFoundError, ProcessLookupError, PermissionError, RuntimeError, subprocess.CalledProcessError) as exc:
            metrics['session_error' if a.real_session_read_only else 'measurement_error'] = repr(exc)
            process.terminate()
            process.wait(timeout=5)
            code = 125
    result = {'run': run, 'exit_code': code, 'process_lifetime_seconds': time.monotonic() - start,
              'lifetime_is_not_startup_or_frame_time': True}
    result.update(metrics)
    if (case / 'window.json').exists():
        result.update(json.loads((case / 'window.json').read_text()))
    samples.append(result)
(out / 'results.json').write_text(json.dumps(samples, indent=2) + '\n')
print(json.dumps(samples, indent=2))
raise SystemExit(0 if all(s['exit_code'] in ((0, -15, 143) if a.measure else (0,)) for s in samples) else 1)
