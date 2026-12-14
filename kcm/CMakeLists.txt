add_definitions(-DTRANSLATION_DOMAIN=\"kcm_ro_settings\")

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH} ${CMAKE_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

find_package(Qt6 REQUIRED COMPONENTS Core DBus Qml Quick)
find_package(KF6 REQUIRED COMPONENTS Config CoreAddons I18n KCMUtils)

set(BUILD_SHARED_LIBS ON)
set(CMAKE_AUTOMOC ON)

kcmutils_add_qml_kcm(kcm_ro_settings INSTALL_NAMESPACE "plasma/kcms/systemsettings")

target_sources(kcm_ro_settings PRIVATE
    rosets.cpp
)

kcmutils_generate_module_data(kcm_ro_settings
    MODULE_DATA_HEADER rosdata.h
    MODULE_DATA_CLASS_NAME RoSettingsData
    SETTINGS_HEADERS rorcsettings.h rosecondary.h
    SETTINGS_CLASSES RorcSettings RoSecondarySettings
)

kconfig_add_kcfg_files(kcm_ro_settings rorcsettings.kcfgc GENERATE_MOC)
kconfig_add_kcfg_files(kcm_ro_settings rosecondary.kcfgc GENERATE_MOC)

target_include_directories(kcm_ro_settings PRIVATE ${CMAKE_CURRENT_BINARY_DIR})

target_link_libraries(kcm_ro_settings PRIVATE
    Qt6::DBus
    Qt6::Qml
    Qt6::Quick
    KF6::ConfigCore
    KF6::CoreAddons
    KF6::I18n
    KF6::KCMUtils
    KF6::KCMUtilsQuick
)

install(FILES settings-ro.desktop
    DESTINATION ${KDE_INSTALL_DATADIR}/systemsettings/categories
)

ki18n_install(po)
