/*
    SPDX-FileCopyrightText: 2026 Ro-ASD Team <ro-asd@project>
    SPDX-License-Identifier: GPL-3.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils

import org.kde.plasma.landingpage.kcm

import org.kde.plasma.core as PlasmaCore

KCMUtils.SimpleKCM {
    id: root

    implicitWidth: Kirigami.Units.gridUnit * 46
    implicitHeight: Kirigami.Units.gridUnit * 40

    ColumnLayout {
        id: mainLayout
        width: root.width
        spacing: Kirigami.Units.largeSpacing * 1.5

        // ==========================================
        // 0. Hero / Bu Bilgisayar Hakkında Kartı (Deepin Style)
        // ==========================================
        Rectangle {
            Layout.fillWidth: true
            radius: 14
            color: Kirigami.Theme.backgroundColor
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
            border.width: 1
            implicitHeight: heroContent.implicitHeight + Kirigami.Units.largeSpacing * 2

            RowLayout {
                id: heroContent
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    margins: Kirigami.Units.largeSpacing * 1.5
                }
                spacing: Kirigami.Units.largeSpacing * 1.5

                Rectangle {
                    width: Kirigami.Units.gridUnit * 4
                    height: width
                    radius: 12
                    color: Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.highlightColor, Kirigami.Theme.backgroundColor, 0.8)

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: Kirigami.Units.iconSizes.huge
                        height: width
                        source: "computer"
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing / 2

                    RowLayout {
                        spacing: Kirigami.Units.mediumSpacing

                        Kirigami.Heading {
                            level: 2
                            text: i18n("This Computer")
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            radius: 8
                            color: Kirigami.Theme.highlightColor
                            implicitWidth: badgeLabel.implicitWidth + Kirigami.Units.largeSpacing
                            implicitHeight: badgeLabel.implicitHeight + Kirigami.Units.smallSpacing

                            QQC2.Label {
                                id: badgeLabel
                                anchors.centerIn: parent
                                text: "Ro-ASD"
                                color: Kirigami.Theme.highlightedTextColor
                                font.weight: Font.Bold
                                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                            }
                        }
                    }

                    QQC2.Label {
                        text: i18n("KDE Plasma 6 Desktop Environment • Ro-ASD Design System")
                        opacity: 0.65
                        font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                    }
                }
            }
        }

        // ==========================================
        // 1. Tema ve Renkler Kartı (Görünüş Seçimi)
        // ==========================================
        Rectangle {
            Layout.fillWidth: true
            radius: 14
            color: Kirigami.Theme.backgroundColor
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
            border.width: 1
            implicitHeight: themeCardCol.implicitHeight + Kirigami.Units.largeSpacing * 2.5

            ColumnLayout {
                id: themeCardCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: Kirigami.Units.largeSpacing * 1.5
                }
                spacing: Kirigami.Units.largeSpacing

                // Kart Başlığı
                RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        source: "preferences-desktop-theme"
                        implicitWidth: Kirigami.Units.iconSizes.medium
                        implicitHeight: Kirigami.Units.iconSizes.medium
                    }

                    ColumnLayout {
                        spacing: 0
                        Kirigami.Heading {
                            level: 3
                            text: i18n("Theme and Appearance")
                            font.weight: Font.DemiBold
                        }
                        QQC2.Label {
                            text: i18n("Choose the system color scheme and the global theme")
                            opacity: 0.65
                            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        }
                    }
                }

                // Tema Kutucukları (Açık, Koyu, Otomatik)
                RowLayout {
                    Layout.alignment: Qt.AlignCenter
                    spacing: Kirigami.Units.largeSpacing * 1.5

                    QQC2.ButtonGroup { id: themeGroup }

                    LookAndFeelBox {
                        id: lightLookAndFeelBox

                        Layout.alignment: Qt.AlignTop

                        packageId: kcm.globalsSettings.defaultLightLookAndFeel
                        variant: LookAndFeel.Variant.Light

                        checked: !kcm.globalsSettings.automaticLookAndFeel && kcm.globalsSettings.lookAndFeelPackage === kcm.globalsSettings.defaultLightLookAndFeel
                        group: themeGroup

                        onToggled: {
                            kcm.globalsSettings.automaticLookAndFeel = false;
                            kcm.globalsSettings.lookAndFeelPackage = kcm.globalsSettings.defaultLightLookAndFeel;
                        }

                        onAccepted: (lnfId) => {
                            kcm.globalsSettings.defaultLightLookAndFeel = lnfId;
                        }

                        KCMUtils.SettingHighlighter {
                            highlight: kcm.globalsSettings.automaticLookAndFeel || kcm.globalsSettings.lookAndFeelPackage != kcm.defaultLookAndFeelPackage
                        }
                    }

                    LookAndFeelBox {
                        id: darkLookAndFeelBox

                        Layout.alignment: Qt.AlignTop

                        packageId: kcm.globalsSettings.defaultDarkLookAndFeel
                        variant: LookAndFeel.Variant.Dark

                        checked: !kcm.globalsSettings.automaticLookAndFeel && kcm.globalsSettings.lookAndFeelPackage === kcm.globalsSettings.defaultDarkLookAndFeel
                        group: themeGroup

                        onToggled: {
                            kcm.globalsSettings.automaticLookAndFeel = false;
                            kcm.globalsSettings.lookAndFeelPackage = kcm.globalsSettings.defaultDarkLookAndFeel;
                        }

                        onAccepted: (lnfId) => {
                            kcm.globalsSettings.defaultDarkLookAndFeel = lnfId;
                        }

                        KCMUtils.SettingHighlighter {
                            highlight: kcm.globalsSettings.automaticLookAndFeel || kcm.globalsSettings.lookAndFeelPackage != kcm.defaultLookAndFeelPackage
                        }
                    }

                    LookAndFeelBox {
                        id: automaticLookAndFeelBox

                        Layout.alignment: Qt.AlignTop

                        popupEnabled: false

                        group: themeGroup

                        text: i18nc("Switch between dark and light look and feel packages automatically", "Automatic")

                        checked: kcm.globalsSettings.automaticLookAndFeel
                        onToggled: kcm.globalsSettings.automaticLookAndFeel = true;

                        preview: SplitView {
                            first: lightLookAndFeelBox.previewImage
                            second: darkLookAndFeelBox.previewImage
                            shutter: 0.15

                            Kirigami.Icon {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Kirigami.Units.smallSpacing
                                source: "lighttable"
                                isMask: true
                                color: "white"
                                width: Kirigami.Units.iconSizes.smallMedium
                                height: width
                            }
                        }

                        KCMUtils.SettingHighlighter {
                            highlight: kcm.globalsSettings.automaticLookAndFeel || kcm.globalsSettings.lookAndFeelPackage != kcm.defaultLookAndFeelPackage
                        }

                        QQC2.ToolTip.text: i18nc("@info:tooltip 1 is the name of a light global theme, 2 is the name of a dark global theme", "Use “%1” by day and “%2” at night", lightLookAndFeelBox.text, darkLookAndFeelBox.text)
                        QQC2.ToolTip.visible: automaticLookAndFeelBox.hovered
                        QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                    }
                }

                // Ek Görünüş Butonları
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    uniformCellSizes: true

                    MostUsedIcon {
                        id: wallpaperKCMButton
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        kcmId: "kcm_wallpaper"
                        visible: kcmAction !== null
                    }

                    MostUsedIcon {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        kcmId: "kcm_lookandfeel"
                        visible: kcmAction !== null
                    }
                }
            }
        }

        // ==========================================
        // 2. Masaüstü Davranışı ve Canlandırma Hızı Kartı
        // ==========================================
        Rectangle {
            Layout.fillWidth: true
            radius: 14
            color: Kirigami.Theme.backgroundColor
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
            border.width: 1
            implicitHeight: behaviorCardCol.implicitHeight + Kirigami.Units.largeSpacing * 2.5

            ColumnLayout {
                id: behaviorCardCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: Kirigami.Units.largeSpacing * 1.5
                }
                spacing: Kirigami.Units.largeSpacing

                // Kart Başlığı
                RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        source: "speedometer"
                        implicitWidth: Kirigami.Units.iconSizes.medium
                        implicitHeight: Kirigami.Units.iconSizes.medium
                    }

                    ColumnLayout {
                        spacing: 0
                        Kirigami.Heading {
                            level: 3
                            text: i18n("Desktop and Animation Speed")
                            font.weight: Font.DemiBold
                        }
                        QQC2.Label {
                            text: i18n("Configure how smooth window animations are and how clicking files behaves")
                            opacity: 0.65
                            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        }
                    }
                }

                // Canlandırma Hızı Slider
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.Label {
                        text: i18n("Animation speed")
                        font.weight: Font.Medium
                    }

                    QQC2.Slider {
                        id: slider
                        Layout.fillWidth: true

                        property var valueMapping: [4, 2, 1.5, 1, 0.75, 0.5, 0]

                        from: 0
                        to: valueMapping.length - 1
                        stepSize: 1
                        snapMode: QQC2.Slider.SnapAlways

                        background: Rectangle {
                            x: slider.leftPadding
                            y: Math.round(slider.topPadding + (slider.availableHeight - height) / 2)
                            implicitWidth: 200
                            implicitHeight: 6
                            width: slider.availableWidth
                            height: 6
                            radius: 3
                            color: Kirigami.Theme.alternateBackgroundColor

                            Rectangle {
                                width: Math.max(0, Math.min(parent.width, slider.visualPosition * parent.width))
                                height: parent.height
                                radius: 3
                                color: slider.enabled ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor

                                Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                            }
                        }

                        handle: Rectangle {
                            x: Math.round(slider.leftPadding + slider.visualPosition * (slider.availableWidth - width))
                            y: Math.round(slider.topPadding + (slider.availableHeight - height) / 2)
                            implicitWidth: 18
                            implicitHeight: 18
                            radius: 9
                            color: Kirigami.Theme.backgroundColor
                            border.color: slider.pressed ? Kirigami.Theme.highlightColor : (slider.hovered ? Kirigami.Theme.highlightColor : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2))
                            border.width: slider.pressed || slider.hovered ? 2 : 1

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width + 6
                                height: parent.height + 6
                                radius: width / 2
                                color: Kirigami.Theme.highlightColor
                                opacity: slider.pressed ? 0.25 : (slider.hovered ? 0.12 : 0)
                                z: -1
                                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                            }

                            scale: slider.pressed ? 1.08 : (slider.hovered ? 1.04 : 1.0)
                            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                            Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                        }

                        onMoved: kcm.globalsSettings.animationDurationFactor = valueMapping[value]
                        value: {
                            let factor = kcm.globalsSettings.animationDurationFactor
                            let index = valueMapping.findIndex(item => item <= factor)
                            return index >= 0 ? index : valueMapping.length - 1
                        }

                        Accessible.name: i18nc("@title:slider", "Animation speed:")

                        KCMUtils.SettingStateBinding {
                            configObject: kcm.globalsSettings
                            settingName: "animationDurationFactor"
                        }
                    }

                    RowLayout {
                        QQC2.Label {
                            text: i18nc("Animation speed", "Slow")
                            opacity: 0.7
                            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        }
                        Item { Layout.fillWidth: true }
                        QQC2.Label {
                            text: i18nc("Animation speed", "Instant")
                            opacity: 0.7
                            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        }
                    }
                }

                // Tıklama Davranışı
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.Label {
                        text: i18nc("part of a sentence: 'Clicking files or folders [opens them/selects them]'", "Clicking files or folders:")
                        font.weight: Font.Medium
                    }

                    RowLayout {
                        spacing: Kirigami.Units.largeSpacing

                        QQC2.ButtonGroup { id: singleClickGroup }

                        QQC2.RadioButton {
                            id: doubleClick
                            text: i18n("Selects the item (double-click to open)")
                            checked: !kcm.globalsSettings.singleClick
                            onToggled: kcm.globalsSettings.singleClick = false
                            QQC2.ButtonGroup.group: singleClickGroup

                            indicator: Rectangle {
                                implicitWidth: 20
                                implicitHeight: 20
                                radius: 10
                                color: doubleClick.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
                                border.color: doubleClick.checked ? Kirigami.Theme.highlightColor : (doubleClick.hovered ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor)
                                border.width: doubleClick.checked ? 0 : 1.5

                                Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                                Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: Kirigami.Theme.highlightedTextColor
                                    opacity: doubleClick.checked ? 1.0 : 0.0
                                    scale: doubleClick.checked ? 1.0 : 0.3

                                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                                    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
                                }
                            }

                            KCMUtils.SettingStateBinding {
                                configObject: kcm.globalsSettings
                                settingName: "singleClick"
                                extraEnabledConditions: singleClick.enabled
                            }
                        }

                        QQC2.RadioButton {
                            id: singleClick
                            text: i18n("Opens the item (single click)")
                            checked: kcm.globalsSettings.singleClick
                            onToggled: kcm.globalsSettings.singleClick = true
                            QQC2.ButtonGroup.group: singleClickGroup

                            indicator: Rectangle {
                                implicitWidth: 20
                                implicitHeight: 20
                                radius: 10
                                color: singleClick.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
                                border.color: singleClick.checked ? Kirigami.Theme.highlightColor : (singleClick.hovered ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor)
                                border.width: singleClick.checked ? 0 : 1.5

                                Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                                Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: Kirigami.Theme.highlightedTextColor
                                    opacity: singleClick.checked ? 1.0 : 0.0
                                    scale: singleClick.checked ? 1.0 : 0.3

                                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                                    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
                                }
                            }

                            KCMUtils.SettingStateBinding {
                                configObject: kcm.globalsSettings
                                settingName: "singleClick"
                            }
                        }
                    }
                }

                // Genel Davranış Butonu
                QQC2.Button {
                    Layout.fillWidth: true
                    visible: kcm.kcmAction("kcm_workspace") !== null
                    // Text and icon come from the module's own action (plasma-desktop landingpage v6.8.4).
                    action: Kirigami.Action {
                        readonly property PlasmaCore.Action kcmAction: kcm.kcmAction("kcm_workspace")
                        fromQAction: kcmAction
                        onTriggered: kcmAction.trigger()
                    }
                }
            }
        }

        // ==========================================
        // 3. Sık Kullanılan Sayfalar Kartı
        // ==========================================
        Rectangle {
            Layout.fillWidth: true
            radius: 14
            color: Kirigami.Theme.backgroundColor
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
            border.width: 1
            visible: recentlyUsedRepeater.count > 0
            implicitHeight: mostUsedCardCol.implicitHeight + Kirigami.Units.largeSpacing * 2.5

            ColumnLayout {
                id: mostUsedCardCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: Kirigami.Units.largeSpacing * 1.5
                }
                spacing: Kirigami.Units.largeSpacing

                // Kart Başlığı
                RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        source: "bookmarks"
                        implicitWidth: Kirigami.Units.iconSizes.medium
                        implicitHeight: Kirigami.Units.iconSizes.medium
                    }

                    ColumnLayout {
                        spacing: 0
                        Kirigami.Heading {
                            level: 3
                            text: i18nc("@title:group for grid of buttons opening kcms", "Most used pages:")
                            font.weight: Font.DemiBold
                        }
                        QQC2.Label {
                            text: i18n("Reach the settings modules you use most with one click")
                            opacity: 0.65
                            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        }
                    }
                }

                GridLayout {
                    id: mostUsedGrid
                    Layout.fillWidth: true
                    columns: 2
                    rowSpacing: Kirigami.Units.smallSpacing
                    columnSpacing: Kirigami.Units.smallSpacing
                    uniformCellWidths: true

                    Repeater {
                        id: recentlyUsedRepeater
                        model: kcm.mostUsedModel

                        delegate: MostUsedIcon {
                            required property var model
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            kcmIcon: model.decoration
                            kcmName: model.display
                            onClicked: kcm.openKCM(model.kcmPlugin)
                        }
                    }
                }
            }
        }
    }
}
