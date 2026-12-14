# Ro settings page (KCM)

`kcm/` builds `kcm_ro_settings`, a KDE System Settings module with its own
top-level `Ro` category (`settings-ro.desktop`, `X-KDE-System-Settings-Category=ro`).

The page edits two things:

- the Ro secondary color in `kdeglobals` (`[Ro] SecondaryColor`), and
- the settings shared by the Ro Plasma widgets in `~/.config/rorc` (KConfig).

On save the module writes the secondary color with `KConfig::Notify`, sends the
`org.kde.KGlobalSettings.notifyChange` palette signal, and pushes the `rorc`
values to running widgets through `org.kde.PlasmaShell.evaluateScript`. If
plasmashell is not running the D-Bus call is ignored.

## rorc contract

| Group | Key | Type | Default |
| --- | --- | --- | --- |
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

The module is packaged separately as `ro-systemsettings-page`, which owns the
KCM plugin, the category desktop file, the generated KCM desktop file and the
Turkish translation. The main `ro-kde-systemsettings` package does not own
these files.
