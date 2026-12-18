# AGENTS.md

This repository adds the Ro screens and the Ro settings pages (small KCMs in
the KDE categories they belong to; no separate Ro category) to KDE Plasma
System Settings, through the Ro skin hook in Ro-ASD's plasma-systemsettings.

## Read first

README.md, docs/ARCHITECTURE.md, docs/RO-SETTINGS-PAGE.md, docs/DEVELOPMENT.md
and .roasd/component.json.

## Scope

Allowed:
- the Ro screens in `overrides/` (the Ro team's redesign of System Settings and
  KCM QML), their manifest groups and Turkish additions
- the Ro skin hook (`hook/`) and its upstream patch (`patches/systemsettings/`)
- the Ro settings pages (`kcm/`)
- Fedora packaging, CI and the Fedora watch

Not here:
- system-wide look of Qt/KDE apps: Ro-Style / Ro-Theme
- distribution identity: ro-asd-branding; desktop defaults: ro-asd-defaults

## Hard rules

- No `LD_PRELOAD`, symbol interposition, library constructors or `QResource`
  shadowing; Ro screens load only through the hook's public QQmlEngine URL
  interceptor. No launcher wrapper, no files owned by other Fedora packages.
- Keep `patches/systemsettings/` to call sites only (the contract test caps it);
  logic belongs in `hook/`.
- Porting a Ro screen to a new upstream version keeps the Ro design and uses the
  upstream `i18n` strings verbatim. Raise `validated` in
  `overrides/skin-groups.json` only after `tests/test-skin-runtime.sh` passes and
  the screens were checked (docs/SKIN-MAINTENANCE.md).
- Preserve KDE security and authentication flows.

## Git workflow

Do not work directly on main. Use a descriptive branch and keep commits
reviewable and scoped.

## Validation

    python3 scripts/validate.py
    python3 tests/test-contract.py

RPM builds and package transactions run only in a disposable Fedora 44
container; see tests/README.md.
