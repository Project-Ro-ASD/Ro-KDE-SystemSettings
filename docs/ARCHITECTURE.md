# Architecture

## Purpose

Ro-KDE-SystemSettings adds Ro-ASD specific settings to KDE Plasma System
Settings. It is not a fork, a wrapper or a replacement of System Settings.

## Decision (2026-12-15)

Earlier versions (0.1.x) tried to restyle System Settings from the outside: a
launcher script with private XDG/QML paths and a Qt stylesheet, about 45 copied
KCM QML files, private category and translation overrides, and an inactive
`LD_PRELOAD` library that interposed `dlopen` and mangled Qt/Kirigami symbols.
That approach could not be activated without symbol interposition, was fragile
against every Qt/Plasma update, duplicated the System Settings menu entry and
shipped copied KDE files without recorded provenance. It was retired in 0.2.0.

A fork of KDE systemsettings was also rejected: Plasma ships several feature
releases per year and Fedora rebuilds follow them; a downstream fork would have
to be rebased on every update and would break Fedora updates when it lagged.

## Extension points used

| Need | KDE mechanism | Owner |
| --- | --- | --- |
| Ro-specific settings | KCM plugin (`kcmutils_add_qml_kcm`, KCMUtils public API) | this repository, `kcm/` |
| Ro top-level category | `share/systemsettings/categories/*.desktop` | this repository, `kcm/` |
| Look and feel | Qt widget style + color scheme (System Settings' QML controls are drawn through `qqc2-desktop-style`, i.e. the active Qt style) | Ro-Style, Ro-Theme |
| Distribution identity | `/etc/os-release`, `kcm-about-distrorc` | ro-asd-branding |
| Hiding modules, defaults | KDE kiosk (`[KDE Control Module Restrictions]`), `/etc/xdg` | ro-asd-defaults |

## Rules

- Never interpose symbols, preload libraries or wrap `/usr/bin/systemsettings`.
- Never install files owned by Fedora packages or copy KDE KCM sources here.
- New Ro settings become pages of `kcm_ro_settings` or new KCMs under the `ro`
  category.
- A change that truly requires System Settings code goes to KDE upstream first.
  Only if that is impossible may a single, version-pinned patch be proposed,
  as a separate architecture decision.

`tests/test-contract.py` enforces the first two rules on every CI run.
