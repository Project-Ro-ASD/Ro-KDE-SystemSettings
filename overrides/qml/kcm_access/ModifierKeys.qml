/*
    SPDX-FileCopyrightText: 2026 Project Ro KDE
    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: root
    spacing: Kirigami.Units.largeSpacing
    Layout.fillWidth: true

    // ==========================================
    // 1. Yapışkan Tuşlar
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Sticky Keys")
        font.weight: Font.DemiBold
        Layout.leftMargin: Kirigami.Units.smallSpacing
    }

    Rectangle {
        Layout.fillWidth: true
        radius: 12
        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        color: Kirigami.Theme.backgroundColor
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
        border.width: 1
        implicitHeight: stickyCol.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: stickyCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Row 1: Yapışkan tuşları etkinleştir
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Sticky Keys")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Use Ctrl, Alt and Shift by pressing them in sequence instead of holding them")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardSettings.stickyKeys
                    onToggled: kcm.keyboardSettings.stickyKeys = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardSettings
                        settingName: "StickyKeys"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.keyboardSettings.stickyKeys
            }

            // Row 2: Yapışkan tuşları kilitle
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.keyboardSettings.stickyKeys

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Lock Sticky Keys")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("A modifier key stays locked after it is pressed twice in a row")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardSettings.stickyKeysLatch
                    onToggled: kcm.keyboardSettings.stickyKeysLatch = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardSettings
                        settingName: "StickyKeysLatch"
                        extraEnabledConditions: kcm.keyboardSettings.stickyKeys
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.keyboardSettings.stickyKeys
            }

            // Row 3: İki tuşa aynı anda basıldığında kapat
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.keyboardSettings.stickyKeys

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Turn Off When Two Keys Are Pressed Together")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Turn sticky keys off when two keys are pressed at the same time")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardSettings.stickyKeysAutoOff
                    onToggled: kcm.keyboardSettings.stickyKeysAutoOff = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardSettings
                        settingName: "StickyKeysAutoOff"
                        extraEnabledConditions: kcm.keyboardSettings.stickyKeys
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.keyboardSettings.stickyKeys
            }

            // Row 4: Sesli uyarı
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.keyboardSettings.stickyKeys

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Play Sound for Modifier Keys")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Play a sound when a modifier key is pressed, locked or released")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardSettings.stickyKeysBeep
                    onToggled: kcm.keyboardSettings.stickyKeysBeep = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardSettings
                        settingName: "StickyKeysBeep"
                        extraEnabledConditions: kcm.keyboardSettings.stickyKeys
                    }
                }
            }
        }
    }

    // ==========================================
    // 2. Kilitleme Tuşları ve Geri Bildirim
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Lock Keys and Feedback")
        font.weight: Font.DemiBold
        Layout.leftMargin: Kirigami.Units.smallSpacing
    }

    Rectangle {
        Layout.fillWidth: true
        radius: 12
        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        color: Kirigami.Theme.backgroundColor
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
        border.width: 1
        implicitHeight: lockCol.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: lockCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Row 1: Kilitleme tuşlarında ses çal
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Play Sound for Lock Keys")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Play a sound when Caps Lock, Num Lock or Scroll Lock is pressed")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardSettings.toggleKeysBeep
                    onToggled: kcm.keyboardSettings.toggleKeysBeep = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardSettings
                        settingName: "ToggleKeysBeep"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            }

            // Row 2: Niteleyici veya kilitleme tuşlarında bildirim göster
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Show notification when modifier or locking keys are used")
                        font.weight: Font.DemiBold
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardSettings.keyboardNotifyModifiers
                    onToggled: kcm.keyboardSettings.keyboardNotifyModifiers = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardSettings
                        settingName: "KeyboardNotifyModifiers"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            }

            // Row 3: Bildirimleri yapılandır
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                Item { Layout.fillWidth: true }

                QQC2.Button {
                    text: i18nc("@action:button", "Configure Notifications…")
                    icon.name: "preferences-desktop-notification"
                    onClicked: kcm.configureKNotify()
                }
            }
        }
    }
}
