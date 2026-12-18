# Development workflow

## Build and try a Ro settings page without installing

    cmake -B build -S . -DCMAKE_BUILD_TYPE=Debug
    cmake --build build
    QT_PLUGIN_PATH="$PWD/build/bin:$QT_PLUGIN_PATH" kcmshell6 kcm_ro_launcher

`kcmshell6` opens the module alone. To see the pages in their System Settings
categories, install the RPM in a test system or VM.

## Adding a setting

1. Add the entry to the matching `.kcfg` file (`rorcsettings.kcfg` for widget
   settings in `~/.config/rorc`, `rosecondary.kcfg` for `kdeglobals`).
2. Bind it in the page it belongs to (`kcm/<page>/ui/main.qml`) through
   `kcm.rorcSettings` / `kcm.roSecondarySettings`; KCMUtils handles load, save,
   defaults and the "changed" state. A setting that fits none of the pages gets
   a new page: a `kcm/<page>/` directory with `ro_add_kcm(kcm_ro_<page>)`, its
   JSON (KDE parent category and weight) and `ui/main.qml`, plus the RPM file
   list and `RO_KCMS` in `tests/lib.sh`.
3. Update the `rorc` contract table in `docs/RO-SETTINGS-PAGE.md`.
4. Add the Turkish string to `kcm/po/tr/kcm_ro_settings.po`.

## Validate

    python3 scripts/validate.py
    python3 tests/test-contract.py

## Fedora baseline

The component targets Fedora 44 x86_64. RPM builds and install/upgrade/remove
tests run in a disposable Fedora 44 container (`tests/README.md`).
