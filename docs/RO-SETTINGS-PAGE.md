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
| `kcm_ro_lockscreen` | Lock Screen Appearance (Kilit Ekranı Görünümü) | Security & Privacy, after Screen Locking |
| `kcm_ro_loginscreen` | Login Screen Appearance (Giriş Ekranı Görünümü) | Security & Privacy, after Login Screen |
| `kcm_ro_bootscreen` | Boot Screen (Önyükleme Ekranı) | Appearance › Colors & Themes, after Splash Screen |

All pages but the login screen share one backend (`rosets.cpp`, linked as a static library into each
plugin; `plugin.cpp.in` makes the plugin factory) and one translation catalog
(`kcm_ro_settings`). Up to 0.2.x this was a single `kcm_ro_settings` page in a
separate Ro category.

## Lock and login screen

`kcm_ro_lockscreen` edits the Ro lock screen options of Ro-KDE-Plasma-Login in
`~/.config/ro-plasma-loginrc` (`[General]`; KConfig writes the root group as
`[General]` and the lock screen reads it with `Settings { category: "" }`):
`Card`, `StatusPosition`, `BatteryStyle`, `ShowQuickSettings`,
`QuickSettingsSliders`, `QuickSettingsOpacity` (20–100 or `menu`),
`ShowNotifications`, `NotificationPosition`, `NotificationContent`.

`kcm_ro_loginscreen` is system-wide and has its own module class. Apply runs the
`org.projectro.loginscreen.save` KAuth action (administrator), which writes:

- `/etc/xdg/ro-login-screenrc` `[Greeter]` `FollowAccent`, `TintWallpaper`, `Card`
  (the record the page and the KDED module read);
- `Card` into the greeter's own `~plasmalogin/.config/ro-plasma-loginrc`, so the
  lock screen keeps the user's choice;
- `/etc/plasmalogin.conf.d/80-ro-accent-tint.conf`
  (`[Greeter][Wallpaper][org.kde.image][General]` `FollowAccent=true`,
  `TintSource=system`) when the wallpaper is tinted, removed otherwise. A value
  saved explicitly on the stock Login Screen page in `/etc/plasmalogin.conf`
  takes precedence over the drop-in;
- the accent colours into the greeter's `kdeglobals`, or the greeter scheme's
  own values when following is off.

The accent colours are only the accent-derived keys of the colour groups
(`loginscreen/roaccentkeys.cpp`). The `ro_login_accent` KDED module watches the
user's `kdeglobals` and runs `org.projectro.loginscreen.syncaccent` (allowed for
the active session without a password) when they change, so the last user to
change the accent wins. The helper accepts only those keys with `r,g,b` values,
does nothing while following is off, and writes files in the plasmalogin home
with that user's filesystem identity.

Both pages show an optional preview of the unsaved values when Ro-KDE-Plasma-Login
provides `/usr/share/ro-plasma-login/preview/` (`LockScreenPreview.qml`,
`GreeterPreview.qml`).

## Boot screen

`kcm_ro_bootscreen` sets the background and accent menu art of the Ro GRUB
theme (ro-theme, `ro-grub-theme enable`): the Ro picture, the Ro picture with
only the waves recoloured to the accent colour (OKLab, lightness kept, sky and
moon untouched; warm gold lines preserved) or the user's own picture, scaled
and cropped to `GRUB_GFXMODE` (1920×1080 when unset). In accent mode the page
also recolours the selected-row box (`select_*.png`), the scrollbar thumb
(`scrollbar_thumb_*.png`) and the Ro ring icons
(`icons/{ro,fedora,gnu-linux,linux}.png`), raising the ring lightness when its
contrast against the selected box over the sky is below 3:1. The page makes a
baseline JPEG and 8-bit non-interlaced RGBA PNGs itself and Apply runs
`org.projectro.bootscreen.apply` (administrator). The helper never decodes
images and runs no commands; it checks the JPEG markers and size (8 MiB), checks
each PNG against a fixed filename list (`MenuArtFiles`), structure and size
(1–64 px, 32 KiB, allowed chunks only), refuses symlinked target files and
sub-folders, and writes only:

- `/var/lib/ro-boot-screen/background.jpg` and `/var/lib/ro-boot-screen/menu/`
  (the fixed list), which `ro-grub-theme enable` puts back after copying the
  packaged theme again (removed when switching back to Ro or custom modes),
- `/boot/grub2/themes/ro/bg.jpg` (the file `theme.txt` names; no `grub2-mkconfig`)
  and the fixed list of menu art PNGs (restored from the packaged theme in Ro
  and custom modes),
- `/etc/xdg/ro-boot-screenrc` `[Grub]` `Background=ro|accent|custom`, `AccentColor`.

When the accent changes after the boot screen was tinted the page offers to apply
it again; it does not ask for the password by itself.

## Panel and colour pages

The other pages edit two things:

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
| ControlCenter | `showDesktopIcon` | String | `filled` (`filled`, `outline`); Apply writes it to the panel's Show Desktop button unless that has an icon of its own |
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
