%global debug_package %{nil}
Name:           ro-kde-systemsettings
Version:        0.2.0
Release:        1.roasd1%{?dist}
Summary:        Ro page for KDE Plasma System Settings
License:        GPL-3.0-or-later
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
BuildRequires:  kf6-rpm-macros
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel

Requires:       plasma-systemsettings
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
desktop-file-validate %{buildroot}%{_datadir}/applications/kcm_ro_settings.desktop
for catalog in kcm/po/*/*.po; do
    msgfmt --check-format -o /dev/null "$catalog"
done

%files
%license LICENSE
%doc README.md docs/RO-SETTINGS-PAGE.md
%{_libdir}/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_settings.so
%{_datadir}/systemsettings/categories/settings-ro.desktop
%{_datadir}/applications/kcm_ro_settings.desktop
%lang(tr) %{_datadir}/locale/tr/LC_MESSAGES/kcm_ro_settings.mo

%changelog
* Tue Dec 15 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.0-1.roasd1
- Ship the Ro page as a regular System Settings KCM with its own Ro category.
- Remove the ro-systemsettings launcher, the inactive preload library, the
  copied KCM QML and the private category and translation overrides.

* Thu Oct 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.1-1.roasd1
- Prepare V2 producer checks and isolate integration to the Ro launcher.

* Thu Oct 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.0-1.roasd1
- Initial release candidate v0.1.0 for Fedora 44 Ro-ASD.
