%global debug_package %{nil}
Name:           ro-kde-systemsettings
Version:        0.5.0
Release:        1.roasd1%{?dist}
Summary:        Ro page and Ro screens for KDE Plasma System Settings
# Ro page: GPL-3.0-or-later. Ro screens are derived from KDE QML files and keep
# their upstream notices (docs/LICENSING.md).
License:        GPL-3.0-only AND GPL-3.0-or-later AND GPL-2.0-or-later AND LGPL-2.0-only AND LGPL-2.0-or-later AND LGPL-2.1-only AND LGPL-3.0-only
URL:            https://github.com/Project-Ro-ASD/Ro-KDE-SystemSettings
Source0:        https://github.com/Project-Ro-ASD/Ro-KDE-SystemSettings/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz

ExclusiveArch:  x86_64

BuildRequires:  desktop-file-utils
BuildRequires:  cmake
BuildRequires:  extra-cmake-modules
BuildRequires:  gcc-c++
BuildRequires:  gettext
BuildRequires:  python3
# Upstream Turkish catalogs merged with the Ro additions (overrides/translations)
BuildRequires:  kinfocenter
BuildRequires:  kcm-plasmalogin
BuildRequires:  kscreen
BuildRequires:  kwin-common
BuildRequires:  plasma-desktop
BuildRequires:  plasma-discover
BuildRequires:  plasma-pa
BuildRequires:  plasma-systemsettings
BuildRequires:  plasma-workspace
BuildRequires:  powerdevil
BuildRequires:  kf6-kauth-devel
BuildRequires:  kf6-kcmutils-devel
BuildRequires:  kf6-kconfig-devel
BuildRequires:  kf6-kcoreaddons-devel
BuildRequires:  kf6-kdbusaddons-devel
BuildRequires:  kf6-ki18n-devel
BuildRequires:  kf6-rpm-macros
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel

Requires:       plasma-systemsettings
# The Ro screens need Ro-ASD's System Settings build with the skin hook.
Requires:       ro-systemsettings-skin-hook >= 2
Requires:       kf6-kirigami
# QML modules imported by kcm/ui/main.qml (weather sources, world clock zones)
Requires:       qt6qml(org.kde.plasma.plasma5support)
Requires:       plasma-workspace

%description
Adds a top-level Ro category and the Ro page to KDE Plasma System Settings.
The page edits the Ro secondary color and the shared settings of the Ro
Plasma widgets. It is a regular KCM plugin: the System Settings application
shipped by Fedora is used unchanged, without wrappers, preloaded libraries or
replaced files.

%prep
%autosetup -n Ro-KDE-SystemSettings-%{version} -p1

%build
%cmake -DCMAKE_BUILD_TYPE=Release
%cmake_build

%install
%cmake_install

%check
for kcm in kcm_ro_secondarycolor kcm_ro_launcher kcm_ro_controlcenter kcm_ro_clock kcm_ro_weather kcm_ro_lockscreen kcm_ro_loginscreen kcm_ro_bootscreen; do
    desktop-file-validate %{buildroot}%{_datadir}/applications/$kcm.desktop
done
for catalog in kcm/po/*/*.po; do
    msgfmt --check-format -o /dev/null "$catalog"
done

%files
%license LICENSE LICENSES/
%doc README.md docs/RO-SETTINGS-PAGE.md
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_secondarycolor.so
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_launcher.so
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_controlcenter.so
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_clock.so
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_weather.so
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_lockscreen.so
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_loginscreen.so
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_bootscreen.so
%{_datadir}/applications/kcm_ro_secondarycolor.desktop
%{_datadir}/applications/kcm_ro_launcher.desktop
%{_datadir}/applications/kcm_ro_controlcenter.desktop
%{_datadir}/applications/kcm_ro_clock.desktop
%{_datadir}/applications/kcm_ro_weather.desktop
%{_datadir}/applications/kcm_ro_lockscreen.desktop
%{_datadir}/applications/kcm_ro_loginscreen.desktop
%{_datadir}/applications/kcm_ro_bootscreen.desktop
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_secondarycolor.mo
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_launcher.mo
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_controlcenter.mo
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_clock.mo
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_weather.mo
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_lockscreen.mo
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_loginscreen.mo
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_bootscreen.mo
%{_datadir}/ro-kde-systemsettings/
%{_datadir}/icons/hicolor/scalable/apps/ro-settings-*.svg
# Login screen accent sync (KAuth helper, polkit actions, KDED module)
%{_libdir}/qt6/plugins/kf6/kded/ro_login_accent.so
%{_libdir}/qt6/plugins/kf6/kded/ro_folder_accent.so
%{_libdir}/qt6/plugins/kf6/kded/ro_second_screen.so
%{_libdir}/qt6/plugins/kf6/kded/ro_splash_background.so
%{_libexecdir}/kf6/kauth/ro_loginscreen_helper
%{_datadir}/dbus-1/system.d/org.projectro.loginscreen.conf
%{_datadir}/dbus-1/system-services/org.projectro.loginscreen.service
%{_datadir}/polkit-1/actions/org.projectro.loginscreen.policy
# Boot screen background (KAuth helper and its polkit action)
%{_libexecdir}/kf6/kauth/ro_bootscreen_helper
%{_datadir}/dbus-1/system.d/org.projectro.bootscreen.conf
%{_datadir}/dbus-1/system-services/org.projectro.bootscreen.service
%{_datadir}/polkit-1/actions/org.projectro.bootscreen.policy
%dir %{_datadir}/plasma/systemsettings
%dir %{_datadir}/plasma/systemsettings/externalmodules
%{_datadir}/plasma/systemsettings/externalmodules/ro-kdeconnect.desktop

%changelog
* Tue Dec 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.5.0-1.roasd1
- The last eight pages stay built after leaving them, so returning to them is
  quick. Needs plasma-systemsettings roasd6; older builds ignore the setting.

* Tue Dec 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.9-1.roasd1
- A submenu such as Application Permissions is no longer empty when it is opened
  again after another category.
- Forward no longer leads to a menu of the previous category.
- Tabs on the Wi-Fi & Networking page have round corners.

* Tue Dec 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.8-1.roasd1
- The clicked menu row is highlighted at once, before the page has loaded.
- The Login Screen page opens about three times faster.
- Search waits for a pause in typing instead of filtering on every key.
- The Wi-Fi & Networking page loads faster (needs plasma-systemsettings roasd5).

* Tue Dec 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.7-1.roasd1
- Button icons no longer disappear in the dark colour scheme (Copy Text on the
  Sound page, Report a Problem).
- Secondary colour choices wrap instead of being cut off in a narrow window.
- The lock screen page slider has an accessible name.

* Tue Dec 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.6-1.roasd1
- The Control Center page can switch the Show Desktop button between the filled
  and the outline icon. An icon chosen by hand is kept.

* Tue Dec 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.5-1.roasd1
- Form rows without a title show their text again (Proxy, Window Behavior,
  File Search); a check box no longer shows its text twice.

* Mon Dec 21 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.4-1.roasd1
- Combo boxes that are enabled no longer look disabled (grey text).

* Mon Dec 21 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.3-1.roasd1
- Boot screen: the accent colour tints only the waves, the menu selection, the
  scroll bar and the Ro ring; the sky and the moon keep their colours.
- New ro_second_screen KDED module: a newly connected screen gets the Ro panel
  and the main screen's wallpaper, once per screen.
- Splash rings follow the accent colour more closely.

* Mon Dec 21 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.2-1.roasd1
- New ro_splash_background KDED module: prepares the blurred current wallpaper and
  the logo in the accent colour for the Ro login splash screen (Ro-Theme 2.2.7).

* Mon Dec 21 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.1-1.roasd1
- Folders with files in them on the desktop follow the accent colour: the
  ro_folder_accent KDED module redraws the previews when it changes (Ro-Theme #97).

* Sun Dec 20 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.4.0-1.roasd1
- Boot Screen page (Colors & Themes): background of the Ro GRUB theme, the Ro
  picture, tinted with the accent colour or the user's own picture, with a preview;
  a narrow KAuth helper writes only the GRUB background (GitHub #54).
- Every sidebar page has its own icon: 14 Ro icons, distinct icons for stock pages
  and categories; requires plasma-systemsettings with Ro skin hook 2 (GitHub #56).
- Login and boot screen pages: closing the password dialog shows a notice instead
  of an error; no password prompt while the Ro GRUB theme is off.
- Buttons: text no longer elided at fractional widths, icons no longer cover the
  first letter, symbolic icons follow the text colour (GitHub #60).
- Secondary Color: presets no longer save "NaN,NaN,NaN" (GitHub #60).
- Control Center: keyboard layout click option in Turkish; CI checks that every
  string of the Ro pages has a Turkish translation (GitHub #60).

* Sun Dec 20 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.3.4-1.roasd1
- Application Launcher page: layout choice (Ro, Classic, KDE Kickoff, category rail,
  cards, compact, category chips), stored as rorc [Launcher] layout (GitHub #58).
- Lock screen and login screen appearance pages (GitHub #55).
- Style: no black pills while a page opens; button text with icon no longer elided (GitHub #53).

* Sun Dec 20 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.3.3-1.roasd1
- Control Center page: new option for what clicking the keyboard layout in the
  panel does (switch to the next layout or open the layout list), stored as
  rorc [ControlCenter] keyboardClick (GitHub #51).

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.3.2-1.roasd1
- Buttons: mnemonic letters are underlined again, "&&" shows a single "&", and
  Alt+letter works on labels containing "&&"; button colours are resolved in
  the control's own theme (GitHub #45).

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.3.1-1.roasd1
- Sound: the speaker and microphone test sheets no longer log a binding loop
  on "implicitHeight" when the page opens (GitHub #35).

* Fri Dec 18 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.3.0-1.roasd1
- Spread the Ro page over System Settings: Secondary Color under Appearance,
  Application Launcher and Control Center under Workspace, Panel Clock and
  Weather under Language & Time; the separate Ro category is gone.
- Secondary color: custom color picker; pages follow Defaults and Reset.
- Sidebar: every subcategory opens its own list (Colors & Themes, Window
  Management, Search, ...); Colors is directly under Appearance.
- Translations, QML errors and category names fixed (GitHub #19-#39).
- Buttons no longer cause a binding loop in dialog button boxes (Login Screen).
- With plasma-systemsettings 6.8.4-1.roasd2 the Ro pages are compiled once
  and cached, not on every start.

* Thu Dec 17 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.2-1.roasd1
- Button and tool button icons are no longer tinted with the text colour;
  full-colour icons (e.g. preferences-desktop, hwinfo) no longer show as a
  solid square.

* Wed Dec 16 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.1-1.roasd1
- Refresh the button palette when the colour scheme changes.
- Buttons with an icon show their text again (Qt 6.11 dropped the mnemonic
  label next to an icon).
- Tabs of QWidget modules and combo boxes no longer clip their text in a
  normal-size window.

* Tue Dec 15 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.0-1.roasd1
- Ship the Ro page as a regular System Settings KCM with its own Ro category.
- Remove the ro-systemsettings launcher, the inactive preload library, the
  copied KCM QML and the private category and translation overrides.

* Thu Oct 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.1-1.roasd1
- Prepare V2 producer checks and isolate integration to the Ro launcher.

* Thu Oct 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.0-1.roasd1
- Initial release candidate v0.1.0 for Fedora 44 Ro-ASD.
