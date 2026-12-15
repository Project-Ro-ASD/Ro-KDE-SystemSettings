# Licensing

- **Ro page** (`kcm/`), **skin hook** (`hook/`) and scripts: original Ro-ASD code.
  The page is GPL-3.0-or-later; the hook is GPL-2.0-or-later because it is
  compiled into KDE System Settings.
- **Ro screens** (`overrides/qml/`): the Ro team's redesign of KDE QML files.
  They are derivative works of the upstream KDE files they replace and keep
  those files' notices and licenses (GPL-2.0-or-later, GPL-3.0-only via
  "GPL-2.0-only OR GPL-3.0-only", LGPL-2.0-only, LGPL-2.0-or-later,
  LGPL-2.1-only via "LGPL-2.1-only OR LGPL-3.0-only", LGPL-3.0-only).
  The package License tag aggregates them; `LICENSES/` holds the texts.
- **Translations** (`overrides/translations/`): Ro additions to KDE catalogs,
  merged at build time with Fedora's installed upstream catalogs; same license
  as the catalog they extend.
- **patches/systemsettings**: a patch to KDE systemsettings (GPL-2.0-or-later).

Some Ro screen files have no SPDX header of their own. Their upstream origin
is recorded in the upstream comparison report of the 0.2.0 work
(see `docs/SKIN-MAINTENANCE.md`); when touching such a file, add the upstream
file's copyright and SPDX lines rather than inventing a license.
