/*
    SPDX-FileCopyrightText: 2026 Project Ro KDE
    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: root
    spacing: Kirigami.Units.largeSpacing
    Layout.fillWidth: true

    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Invert Colors")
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
        implicitHeight: invertCol.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: invertCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Row 1: Renkleri Tersine Çevir
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:radio Invert screen colors when a system bell is rung", "Invert screen colors")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Inverts screen colors to reduce eye strain or improve readability")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.invertSettings.invert
                    onToggled: kcm.invertSettings.invert = checked

                    KCM.SettingStateBinding {
                        configObject: kcm.invertSettings
                        settingName: "Invert"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.invertSettings.invert
            }

            // Row 2: Kısayol Yapılandır
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.invertSettings.invert

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@action:button", "Invert Shortcut")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Configure a shortcut to invert colors instantly")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Button {
                    text: i18nc("@action:button", "Configure Shortcuts…")
                    icon.name: "preferences-desktop-keyboard-shortcut"
                    onClicked: kcm.configureInvertShortcuts()
                }
            }
        }
    }
}
