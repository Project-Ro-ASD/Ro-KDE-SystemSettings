# Architecture

## Purpose

Ro-KDE-SystemSettings delivers the Ro look of KDE Plasma System Settings —
the Ro shell (sidebar, category cards, navigation) and the redesigned KCM
pages written by the Ro team — plus the Ro settings page. It does this
without forking System Settings and without interposing on it.

## Components

| Part | Where | What |
| --- | --- | --- |
| Ro skin hook | `hook/roskin.{h,cpp}`, `patches/systemsettings/0001-ro-skin-hook.patch` | Compiled into Ro-ASD's rebuild of Fedora's `plasma-systemsettings`. The upstream patch only calls the hook (≈13 lines in `main.cpp`, `SidebarMode.cpp`, `SettingsBase.cpp`, `app/CMakeLists.txt`). `0003-keep-left-pages.patch` keeps left QML pages built (`pages` in `overrides/skin-groups.json`); pages with their own QML engine, such as the network page, always close, because Qt shares composite types between engines and later pages would fail to load. Provides `ro-systemsettings-skin-hook = N` (2: the manifest's module placement may also set an icon). |
| Ro screens | `overrides/` | The Ro team's QML for the shell, 15 KCMs, Kirigami forms and controls, plus categories, Turkish catalogs and a Qt Widgets style sheet. `overrides/qml/overrides.qrc` maps every Ro file to the upstream resource path it replaces. |
| Skin manifest | `scripts/generate-skin.py`, `overrides/skin-groups.json` | Built into `/usr/share/ro-kde-systemsettings/skin/manifest.json`: groups of overrides with the upstream versions they were validated against. |
| Ro settings pages | `kcm/` | Eight ordinary KCMs (`kcm_ro_secondarycolor`, `kcm_ro_launcher`, `kcm_ro_controlcenter`, `kcm_ro_clock`, `kcm_ro_weather`, `kcm_ro_lockscreen`, `kcm_ro_loginscreen`, `kcm_ro_bootscreen`) placed in the KDE categories they belong to; one shared backend, the login and boot screen pages have their own class. |
| Ro icons | `icons/hicolor/scalable/apps/ro-settings-*.svg` | Papirus-style icons for the Ro pages and for stock pages that had none of their own; installed to hicolor. `overrides/skin-groups.json` placement `icon` and the category files give every sidebar page its own picture; `tests/settings-tree/icon-duplicates.py` checks it on a Ro system. |
| Boot screen background | `bootscreen/`, `kcm/bootscreen/` | KAuth helper `org.projectro.bootscreen` (administrator) writing only the Ro GRUB background, the fixed list of accent menu art PNGs, their state copies in `/var/lib/ro-boot-screen/`, and `/etc/xdg/ro-boot-screenrc`; see `docs/RO-SETTINGS-PAGE.md`. |
| Login screen accent sync | `loginscreen/` | KAuth helper `org.projectro.loginscreen` (save: admin; syncaccent: active session) and the `ro_login_accent` KDED module; see `docs/RO-SETTINGS-PAGE.md`. |
| Folder preview accent | `folderaccent/` | `ro_folder_accent` KDED module: redraws the desktop's folder previews when the accent colour changes (Ro-Theme #97), through Plasma's scripting interface. |
| Second screen | `secondscreen/` | `ro_second_screen` KDED module: on a Ro desktop, gives each newly connected screen the Ro panel (`org.ro.desktop` template) and the wallpaper of the main screen, once per screen, through Plasma's scripting interface. |
| Splash background | `splashbackground/` | `ro_splash_background` KDED module: prepares the blurred/tinted background and accent-recoloured logo sheet under `<GenericCacheLocation>/ro-splash/` for the Ro login splash screen; `splashimages.{h,cpp}` contains plain Qt Core/Gui image helpers. |
| Packaging | `packaging/fedora/` | `plasma-systemsettings` (Fedora name, `.roasdN` release) and `ro-kde-systemsettings`. |

## How the screens are loaded

System Settings creates one `QQmlEngine` (`SidebarMode.cpp`) for its shell and
passes it to every KCM it loads (`ModuleView` → `KCModuleLoader`). KCM pages
come from `qrc:/kcm/<plugin>/main.qml`, the shell from
`qrc:/qt/qml/org/kde/systemsettings/`.

The hook installs a `QQmlAbstractUrlInterceptor` (public Qt API) on that
engine. When a qrc URL in an overridden directory is requested, the directory
is mirrored once per process into a private temporary directory: the stock
files are copied from the running KDE build, the Ro files are placed on top,
and the engine loads from the mirror. Unchanged sibling files therefore always
match the installed upstream version. `qmldir` files are never redirected, so
module and plugin registration stay stock. Ro-only QML modules
(`org.kde.systemsettings.nav`) are added with `QQmlEngine::addImportPath`.
Ro catalogs are bound with `KLocalizedString::addDomainLocaleDir`, Ro category
files are searched before the stock ones.

## Safety rules

- **Version guard.** Each group records the Plasma / KF / Qt `major.minor` it
  was validated against. At start the hook compares them with the running
  versions; a mismatching group stays inactive and the stock KDE screen is
  shown. A group whose dependency (`needs`) is inactive is inactive too. A
  half-broken Ro screen must never appear.
- **Fallback.** No manifest, an invalid manifest, a missing file or a module
  that cannot be mirrored → stock System Settings. `RO_SYSTEMSETTINGS_SKIN=0`
  disables the skin for support and comparison.
- **Scope.** Only System Settings' own engine is affected. `kcmshell6` and
  other applications keep stock KDE screens.
- **Forbidden.** `LD_PRELOAD`, symbol interposition, library constructors,
  `QResource` shadowing, launcher wrappers and files owned by other Fedora
  packages. `tests/test-contract.py` enforces this and caps the upstream patch
  size.

## Why not the earlier approaches

- *0.1.x preload library*: shadowed resources by loading before the
  executable (only possible with `LD_PRELOAD`) and hooked mangled Qt symbols;
  fragile on every Qt/KDE update and never shipped in an active form.
- *Fork of systemsettings*: every Plasma release would need a full rebase.
- *KCM-only (0.2.0 draft)*: dropped the Ro team's screens.

## Updates

Ro-ASD repositories have priority over Fedora, so Fedora's
`plasma-systemsettings` updates reach users only through our rebuild. A new
Plasma, KF or Qt version is never picked up silently: the Fedora watch opens an
issue, a maintainer rebases the patch, checks every Ro screen against the new
upstream and only then raises the `validated` versions. Until then the version
guard shows stock screens. See `docs/SKIN-MAINTENANCE.md`.
