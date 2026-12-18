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
    // 1. Yavaş Tuşlar
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Slow Keys")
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
        implicitHeight: slowCol.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: slowCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Row 1: Yavaş tuşlar aç/kapa
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Enable Slow Keys")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Keys must be held for a while before they are accepted")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardFiltersSettings.slowKeys
                    onToggled: kcm.keyboardFiltersSettings.slowKeys = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardFiltersSettings
                        settingName: "SlowKeys"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.keyboardFiltersSettings.slowKeys
            }

            // Row 2: Gecikme süresi
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.keyboardFiltersSettings.slowKeys

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label:spinbox", "Acceptance Delay")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("How long a key must be held to count as pressed (ms)")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.SpinBox {
                    from: 100
                    to: 10000
                    stepSize: 50
                    value: kcm.keyboardFiltersSettings.slowKeysDelay
                    onValueModified: kcm.keyboardFiltersSettings.slowKeysDelay = value
                    textFromValue: val => val + " ms"

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardFiltersSettings
                        settingName: "SlowKeysDelay"
                        extraEnabledConditions: kcm.keyboardFiltersSettings.slowKeys
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.keyboardFiltersSettings.slowKeys
            }

            // Row 3: Tuşa basıldığında ses
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.keyboardFiltersSettings.slowKeys

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Play Sound When a Key Is Pressed")
                        font.weight: Font.DemiBold
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardFiltersSettings.slowKeysPressBeep
                    onToggled: kcm.keyboardFiltersSettings.slowKeysPressBeep = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardFiltersSettings
                        settingName: "SlowKeysPressBeep"
                        extraEnabledConditions: kcm.keyboardFiltersSettings.slowKeys
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.keyboardFiltersSettings.slowKeys
            }

            // Row 4: Tuş kabul edildiğinde ses
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.keyboardFiltersSettings.slowKeys

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Play Sound When a Key Is Accepted")
                        font.weight: Font.DemiBold
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardFiltersSettings.slowKeysAcceptBeep
                    onToggled: kcm.keyboardFiltersSettings.slowKeysAcceptBeep = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardFiltersSettings
                        settingName: "SlowKeysAcceptBeep"
                        extraEnabledConditions: kcm.keyboardFiltersSettings.slowKeys
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.keyboardFiltersSettings.slowKeys
            }

            // Row 5: Tuş reddedildiğinde ses
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.keyboardFiltersSettings.slowKeys

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Play Sound When a Key Is Rejected")
                        font.weight: Font.DemiBold
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardFiltersSettings.slowKeysRejectBeep
                    onToggled: kcm.keyboardFiltersSettings.slowKeysRejectBeep = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardFiltersSettings
                        settingName: "SlowKeysRejectBeep"
                        extraEnabledConditions: kcm.keyboardFiltersSettings.slowKeys
                    }
                }
            }
        }
    }

    // ==========================================
    // 2. Sıçrama Tuşları
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Bounce Keys")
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
        implicitHeight: bounceCol.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: bounceCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Row 1: Sıçrama tuşları aç/kapa
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Enable Bounce Keys")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Ignores quick, accidental repeated presses of the same key")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardFiltersSettings.bounceKeys
                    onToggled: kcm.keyboardFiltersSettings.bounceKeys = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardFiltersSettings
                        settingName: "BounceKeys"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.keyboardFiltersSettings.bounceKeys
            }

            // Row 2: Gecikme süresi
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.keyboardFiltersSettings.bounceKeys

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label:spinbox", "Ignore Duration")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("How long to wait before the same key is accepted again (ms)")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.SpinBox {
                    from: 5
                    to: 10000
                    stepSize: 20
                    value: kcm.keyboardFiltersSettings.bounceKeysDelay
                    onValueModified: kcm.keyboardFiltersSettings.bounceKeysDelay = value
                    textFromValue: val => val + " ms"

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardFiltersSettings
                        settingName: "BounceKeysDelay"
                        extraEnabledConditions: kcm.keyboardFiltersSettings.bounceKeys
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.keyboardFiltersSettings.bounceKeys
            }

            // Row 3: Reddedildiğinde ses
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.keyboardFiltersSettings.bounceKeys

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Play Sound When Rejected")
                        font.weight: Font.DemiBold
                    }
                }

                QQC2.Switch {
                    checked: kcm.keyboardFiltersSettings.bounceKeysRejectBeep
                    onToggled: kcm.keyboardFiltersSettings.bounceKeysRejectBeep = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.keyboardFiltersSettings
                        settingName: "BounceKeysRejectBeep"
                        extraEnabledConditions: kcm.keyboardFiltersSettings.bounceKeys
                    }
                }
            }
        }
    }
}
