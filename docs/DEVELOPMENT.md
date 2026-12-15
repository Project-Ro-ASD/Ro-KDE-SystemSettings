# Development workflow

## Build and try the Ro page without installing

    cmake -B build -S . -DCMAKE_BUILD_TYPE=Debug
    cmake --build build
    QT_PLUGIN_PATH="$PWD/build/bin:$QT_PLUGIN_PATH" kcmshell6 kcm_ro_settings

`kcmshell6` opens the module alone. To see it inside System Settings with the
Ro category, the plugin and `kcm/settings-ro.desktop` must be found on the
normal lookup paths; install the RPM in a test system or VM for that.

## Adding a setting

1. Add the entry to the matching `.kcfg` file (`rorcsettings.kcfg` for widget
   settings in `~/.config/rorc`, `rosecondary.kcfg` for `kdeglobals`).
2. Bind it in `kcm/ui/main.qml` through `kcm.rorcSettings` /
   `kcm.roSecondarySettings`; KCMUtils handles load, save, defaults and the
   "changed" state.
3. Update the `rorc` contract table in `docs/RO-SETTINGS-PAGE.md`.
4. Add the Turkish string to `kcm/po/tr/kcm_ro_settings.po`.

## Validate

    python3 scripts/validate.py
    python3 tests/test-contract.py

## Fedora baseline

The component targets Fedora 44 x86_64. RPM builds and install/upgrade/remove
tests run in a disposable Fedora 44 container (`tests/README.md`).
