# The Ro settings are spread over System Settings as ordinary KCMs, each in the
# category where the setting belongs (see docs/RO-SETTINGS-PAGE.md). They share
# one backend (rosets.cpp: the rorc and kdeglobals skeletons and the push to the
# running Ro widgets) and one translation catalog.
add_definitions(-DTRANSLATION_DOMAIN=\"kcm_ro_settings\")

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH} ${CMAKE_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

find_package(Qt6 REQUIRED COMPONENTS Core DBus Qml Quick)
find_package(KF6 REQUIRED COMPONENTS Auth Config CoreAddons DBusAddons I18n KCMUtils)

set(CMAKE_AUTOMOC ON)

add_library(ro_settings_backend STATIC rosets.cpp)
set_target_properties(ro_settings_backend PROPERTIES POSITION_INDEPENDENT_CODE ON)
kcmutils_generate_module_data(ro_settings_backend
    MODULE_DATA_HEADER rosdata.h
    MODULE_DATA_CLASS_NAME RoSettingsData
    SETTINGS_HEADERS rorcsettings.h rosecondary.h rolock.h
    SETTINGS_CLASSES RorcSettings RoSecondarySettings RoLockSettings
)
kconfig_add_kcfg_files(ro_settings_backend rorcsettings.kcfgc GENERATE_MOC)
kconfig_add_kcfg_files(ro_settings_backend rosecondary.kcfgc GENERATE_MOC)
kconfig_add_kcfg_files(ro_settings_backend rolock.kcfgc GENERATE_MOC)
target_include_directories(ro_settings_backend PUBLIC ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_CURRENT_BINARY_DIR})
target_link_libraries(ro_settings_backend PUBLIC
    ro_loginscreen_common
    Qt6::DBus
    Qt6::Qml
    Qt6::Quick
    KF6::ConfigCore
    KF6::ConfigGui
    KF6::CoreAddons
    KF6::I18n
    KF6::KCMUtils
    KF6::KCMUtilsQuick
)

# ro_add_kcm(<plugin id>) in a subdirectory holding <plugin id>.json and ui/.
function(ro_add_kcm name)
    set(RO_KCM_JSON "${CMAKE_CURRENT_SOURCE_DIR}/${name}.json")
    configure_file(${PROJECT_SOURCE_DIR}/kcm/plugin.cpp.in ${CMAKE_CURRENT_BINARY_DIR}/plugin.cpp @ONLY)
    kcmutils_add_qml_kcm(${name} SOURCES ${CMAKE_CURRENT_BINARY_DIR}/plugin.cpp INSTALL_NAMESPACE "plasma/kcms/systemsettings")
    target_link_libraries(${name} PRIVATE ro_settings_backend)
endfunction()

set(RO_KCMS kcm_ro_secondarycolor kcm_ro_launcher kcm_ro_controlcenter kcm_ro_clock kcm_ro_weather kcm_ro_lockscreen kcm_ro_loginscreen kcm_ro_bootscreen)
add_subdirectory(secondarycolor)
add_subdirectory(launcher)
add_subdirectory(controlcenter)
add_subdirectory(clock)
add_subdirectory(weather)
add_subdirectory(lockscreen)
add_subdirectory(loginscreen)
add_subdirectory(bootscreen)

# KCMUtils reads a KCM's QML strings from the catalog named after its plugin
# id, so the one shared catalog (po/<lang>/kcm_ro_settings.po) is installed
# once per page.
find_program(MSGFMT_EXECUTABLE msgfmt REQUIRED)
file(GLOB ro_po_files ${CMAKE_CURRENT_SOURCE_DIR}/po/*/kcm_ro_settings.po)
foreach(po_file ${ro_po_files})
    get_filename_component(lang_dir ${po_file} DIRECTORY)
    get_filename_component(lang ${lang_dir} NAME)
    set(mo_file ${CMAKE_CURRENT_BINARY_DIR}/kcm_ro_settings-${lang}.mo)
    add_custom_command(OUTPUT ${mo_file}
        COMMAND ${MSGFMT_EXECUTABLE} --check -o ${mo_file} ${po_file}
        DEPENDS ${po_file})
    list(APPEND ro_mo_files ${mo_file})
    foreach(kcm ${RO_KCMS})
        install(FILES ${mo_file} DESTINATION ${KDE_INSTALL_LOCALEDIR}/${lang}/LC_MESSAGES RENAME ${kcm}.mo)
    endforeach()
endforeach()
add_custom_target(ro_settings_translations ALL DEPENDS ${ro_mo_files})
