# Ro settings page (KCM)

The Ro settings have no category of their own. `kcm/` builds one small KCM per
topic and places it, through its JSON metadata, in the KDE category where that
setting belongs:

| KCM | Page | Category |
| --- | --- | --- |
| `kcm_ro_secondarycolor` | Secondary Color (Ara Renk) | Appearance & Style, right after Colors |
| `kcm_ro_launcher` | Application Launcher (Uygulama Başlatıcı) | Workspace |
| `kcm_ro_controlcenter` | Control Center (Kontrol Merkezi) | Workspace |
| `kcm_ro_clock` | Panel Clock (Panel Saati), world clocks | Language & Time |
| `kcm_ro_weather` | Weather (Hava Durumu) | Language & Time |

All five share one backend (`rosets.cpp`, linked as a static library into each
plugin; `plugin.cpp.in` makes the plugin factory) and one translation catalog
(`kcm_ro_settings`). Up to 0.2.x this was a single `kcm_ro_settings` page in a
separate Ro category.

The pages edit two things:

- the Ro secondary color in `kdeglobals` (`[Ro] SecondaryColor`), and
- the settings shared by the Ro Plasma widgets in `~/.config/rorc` (KConfig).

On save the module writes the secondary color with `KConfig::Notify`, sends the
`org.kde.KGlobalSettings.notifyChange` palette signal, and pushes the `rorc`
values to running widgets through `org.kde.PlasmaShell.evaluateScript`. If
plasmashell is not running the D-Bus call is ignored.

## rorc contract

| Group | Key | Type | Default |
| --- | --- | --- | --- |
| Launcher | `layout` | String | `ro` (`ro`, `classic`, `kickoff`, `rail`, `cards`, `compact`, `chips`) |
| Launcher | `menuLabel` | String | empty |
| Launcher | `appNameFormat` | Int | `0` (0 name only, 1 generic only, 2 name (generic), 3 generic (name)) |
| Launcher | `favoritesDisplay` | Int | `0` (0 grid, 1 list) |
| Launcher | `applicationsDisplay` | Int | `1` (0 grid, 1 list) |
| Launcher | `alphaSort` | Bool | `false` |
| Launcher | `compactMode` | Bool | `false` |
| Launcher | `switchCategoryOnHover` | Bool | `false` |
| Launcher | `showRecentFiles` | Bool | `true` |
| Launcher | `highlightNewlyInstalledApps` | Bool | `true` |
| Launcher | `paneSwap` | Bool | `false` |
| Launcher | `primaryActions` | Int | `0` (0 power, 1 session, 2 custom, 3 power and session) |
| Launcher | `showActionButtonCaptions` | Bool | `true` |
| Weather | `source` | String | empty |
| Weather | `temperatureUnit` | Int | `0` (0 Celsius, 1 Fahrenheit) |
| ControlCenter | `layout` | String | `tray` (`tray`, `ro`, `kartlar`, `halka`, `sekmeler`) |
| ControlCenter | `keyboardClick` | String | `switch` (`switch`, `page`) |
| Clock | `use24hFormat` | Int | `2` (0 12-hour, 1 locale, 2 24-hour) |
| Clock | `showSeconds` | Bool | `false` |
| Clock | `showDate` | Bool | `false` |
| Clock | `firstDayOfWeek` | Int | `-1` (-1 locale, 1 Monday .. 7 Sunday) |
| Clock | `worldClockZones` | StringList | empty |

`tileOrder` and `tileHidden` in the Control Center widget are not stored in
`rorc`; the page's **Reset tile order** button pushes the defaults to running
`org.ro.controlcenter` widgets only.

## Secondary color

`kdeglobals` group `[Ro]`, key `SecondaryColor`:

- `accent` — follow the accent color (the default; writing the default deletes
  the entry),
- `off` — disable the secondary color,
- `r,g,b` — a fixed color.

## Packaging

The module, the category desktop file, the generated KCM desktop file and the
Turkish translation are packaged as `ro-kde-systemsettings`.
