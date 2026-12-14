%global debug_package %{nil}
Name:           ro-kde-systemsettings
Version:        0.2.0
Release:        1.roasd1%{?dist}
Summary:        Ro-ASD downstream customization layer for KDE Plasma System Settings
License:        GPL-3.0-only AND GPL-3.0-or-later AND GPL-2.0-or-later AND LGPL-2.0-only AND LGPL-2.0-or-later AND LGPL-2.1-only AND LGPL-3.0-only
URL:            https://github.com/Project-Ro-ASD/Ro-KDE-SystemSettings
Source0:        https://github.com/Project-Ro-ASD/Ro-KDE-SystemSettings/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz

ExclusiveArch:  x86_64

BuildRequires:  desktop-file-utils
BuildRequires:  cmake
BuildRequires:  extra-cmake-modules
BuildRequires:  gcc-c++
BuildRequires:  gettext
BuildRequires:  kf6-kcmutils-devel
BuildRequires:  kf6-kconfig-devel
BuildRequires:  kf6-kcoreaddons-devel
BuildRequires:  kf6-ki18n-devel
BuildRequires:  kf6-kirigami-devel
BuildRequires:  kf6-rpm-macros
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel
BuildRequires:  qt6-qtquickcontrols2-devel

Requires:       plasma-systemsettings >= 6.0
Requires:       qt6-qtquickcontrols2
Requires:       kf6-kirigami

%description
Ro-KDE-SystemSettings provides a separate launcher with process-local category
metadata, Turkish translations and a Qt Widgets style sheet for Fedora System
Settings. Experimental QML resources and the inactive loader are included for
review; custom sidebar, accordion and card activation is not yet supported.
The Fedora System Settings executable and authentication paths are preserved.

%package -n ro-systemsettings-page
Summary:        Ro page for KDE System Settings
Requires:       plasma-systemsettings

%description -n ro-systemsettings-page
The Ro page adds a top-level Ro category to KDE System Settings. It edits the
Ro secondary color and the shared settings of the Ro Plasma widgets stored in
the Ro configuration file.

%prep
%autosetup -n Ro-KDE-SystemSettings-%{version} -p1

%build
%cmake -DCMAKE_BUILD_TYPE=Release
%cmake_build

%install
%cmake_install

%check
desktop-file-validate packaging/fedora/ro-systemsettings.desktop
for catalog in overrides/translations/*.po kcm/po/*/*.po; do
    msgfmt --check-format -o /dev/null "$catalog"
done

%files
%license LICENSE LICENSES/
%doc docs/LICENSING.md
%doc README.md
%{_bindir}/ro-systemsettings
%dir %{_libdir}/ro-kde-systemsettings
%{_libdir}/ro-kde-systemsettings/libsystemsettings_override.so
%{_libdir}/ro-kde-systemsettings/qml/
%dir %{_datadir}/ro-kde-systemsettings
%{_datadir}/ro-kde-systemsettings/overrides.rcc
%{_datadir}/ro-kde-systemsettings/tabs.qss
%{_datadir}/ro-kde-systemsettings/qml/
%{_datadir}/ro-kde-systemsettings/systemsettings/
%lang(tr) %{_datadir}/ro-kde-systemsettings/locale/
%{_datadir}/ro-kde-systemsettings/applications/
%{_datadir}/applications/ro-systemsettings.desktop

%files -n ro-systemsettings-page
%license LICENSE
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_settings.so
%{_datadir}/systemsettings/categories/settings-ro.desktop
%{_datadir}/applications/kcm_ro_settings.desktop
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_settings.mo

%changelog
* Tue Dec 15 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.0-1.roasd1
- Add the ro-systemsettings-page subpackage with the Ro page for System Settings.
- Publish both binary RPMs and the SRPM in the release contract.

* Thu Oct 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.1-1.roasd1
- Prepare V2 producer checks and isolate integration to the Ro launcher.

* Thu Oct 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.0-1.roasd1
- Initial release candidate v0.1.0 for Fedora 44 Ro-ASD.
