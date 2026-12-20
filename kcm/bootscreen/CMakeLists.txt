# The boot screen page has its own module class: it makes the picture and saves it
# through the org.projectro.bootscreen KAuth helper.
kcmutils_add_qml_kcm(kcm_ro_bootscreen SOURCES robootscreenkcm.cpp INSTALL_NAMESPACE "plasma/kcms/systemsettings")
target_link_libraries(kcm_ro_bootscreen PRIVATE ro_bootscreen_common KF6::AuthCore KF6::ConfigCore KF6::CoreAddons KF6::I18n KF6::KCMUtilsQuick)
