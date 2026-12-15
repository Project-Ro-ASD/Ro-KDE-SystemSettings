# AGENTS.md

This repository adds the Ro page (a KCM) and the Ro category to KDE Plasma
System Settings. It does not fork, wrap, patch or restyle System Settings.

## Read first

README.md, docs/ARCHITECTURE.md, docs/RO-SETTINGS-PAGE.md, docs/DEVELOPMENT.md
and .roasd/component.json.

## Scope

Allowed:
- the `kcm_ro_settings` module (C++, QML, KConfig XT, translations)
- further Ro KCMs under the `ro` System Settings category
- Fedora packaging and tests for those modules

Not here:
- look and feel of System Settings or KDE controls: Ro-Style / Ro-Theme
- distribution identity and the About page: ro-asd-branding
- desktop/system defaults, kiosk restrictions: ro-asd-defaults

## Hard rules

- No `LD_PRELOAD`, `dlsym`/`RTLD_NEXT` interposition or library constructors.
- No launcher wrapping `/usr/bin/systemsettings`, no second System Settings
  menu entry.
- No copied KDE KCM/System Settings source or QML, no files owned by Fedora
  packages.
- Preserve KDE security and authentication flows.
- A change that needs System Settings code goes to KDE upstream; a downstream
  patch needs a separate, documented architecture decision.

`tests/test-contract.py` enforces these rules in CI.

## Git workflow

Do not work directly on main. Use a descriptive branch and keep commits
reviewable and scoped.

## Validation

    python3 scripts/validate.py
    python3 tests/test-contract.py

RPM builds and package transactions run only in a disposable Fedora 44
container; see tests/README.md.
