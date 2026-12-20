# The login screen page has its own module class: its values are system-wide and
# saved through the org.projectro.loginscreen KAuth helper.
kcmutils_add_qml_kcm(kcm_ro_loginscreen SOURCES rologinscreen.cpp INSTALL_NAMESPACE "plasma/kcms/systemsettings")
target_link_libraries(kcm_ro_loginscreen PRIVATE ro_loginscreen_common KF6::AuthCore KF6::ConfigCore KF6::CoreAddons KF6::I18n KF6::KCMUtilsQuick)
