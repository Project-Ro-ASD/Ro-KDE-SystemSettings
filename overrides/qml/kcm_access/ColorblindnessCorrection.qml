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
        text: i18nc("@title Category name in sidebar", "Color Blindness Correction")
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
        implicitHeight: colorCol.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: colorCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Row 1: Etkinleştir
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Enable Color Blindness Filter")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Adjusts color tones that are hard for you to tell apart")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.colorblindnessCorrectionSettings.colorblindnessCorrection
                    onToggled: kcm.colorblindnessCorrectionSettings.colorblindnessCorrection = checked

                    KCM.SettingStateBinding {
                        configObject: kcm.colorblindnessCorrectionSettings
                        settingName: "ColorblindnessCorrection"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.colorblindnessCorrectionSettings.colorblindnessCorrection
            }

            // Row 2: Sorunlu Renkler
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.colorblindnessCorrectionSettings.colorblindnessCorrection

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label:listbox", "Affected Colors")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Choose the filter that matches your type of color vision deficiency")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.ComboBox {
                    currentIndex: kcm.colorblindnessCorrectionSettings.mode
                    textRole: "text"
                    valueRole: "value"
                    model: [
                        { value: 0, text: i18nc("@option", "Red & purple (Protanopia)") },
                        { value: 1, text: i18nc("@option", "Green & purple (Deuteranopia)") },
                        { value: 2, text: i18nc("@option", "Yellow, green & purple (Tritanopia)") },
                        { value: 3, text: i18nc("@option", "All (Grayscale)") },
                    ]
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 13

                    KCM.SettingStateBinding {
                        configObject: kcm.colorblindnessCorrectionSettings
                        settingName: "Mode"
                    }

                    onActivated: kcm.colorblindnessCorrectionSettings.mode = currentValue
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.colorblindnessCorrectionSettings.colorblindnessCorrection
            }

            // Row 3: Yoğunluk
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.colorblindnessCorrectionSettings.colorblindnessCorrection

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label", "Correction Intensity")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("How strongly colors are transformed")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Slider {
                    id: intensitySlider
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    from: 0.05
                    to: 1.0
                    value: kcm.colorblindnessCorrectionSettings.intensity
                    onMoved: kcm.colorblindnessCorrectionSettings.intensity = value

                    background: Rectangle {
                        x: intensitySlider.leftPadding
                        y: Math.round(intensitySlider.topPadding + (intensitySlider.availableHeight - height) / 2)
                        implicitWidth: 200
                        implicitHeight: 6
                        width: intensitySlider.availableWidth
                        height: 6
                        radius: 3
                        color: Kirigami.Theme.alternateBackgroundColor

                        Rectangle {
                            width: Math.max(0, Math.min(parent.width, intensitySlider.visualPosition * parent.width))
                            height: parent.height
                            radius: 3
                            color: intensitySlider.enabled ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor

                            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                        }
                    }

                    handle: Rectangle {
                        x: Math.round(intensitySlider.leftPadding + intensitySlider.visualPosition * (intensitySlider.availableWidth - width))
                        y: Math.round(intensitySlider.topPadding + (intensitySlider.availableHeight - height) / 2)
                        implicitWidth: 18
                        implicitHeight: 18
                        radius: 9
                        color: Kirigami.Theme.backgroundColor
                        border.color: intensitySlider.pressed ? Kirigami.Theme.highlightColor : (intensitySlider.hovered ? Kirigami.Theme.highlightColor : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2))
                        border.width: intensitySlider.pressed || intensitySlider.hovered ? 2 : 1

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width + 6
                            height: parent.height + 6
                            radius: width / 2
                            color: Kirigami.Theme.highlightColor
                            opacity: intensitySlider.pressed ? 0.25 : (intensitySlider.hovered ? 0.12 : 0)
                            z: -1
                            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                        }

                        scale: intensitySlider.pressed ? 1.08 : (intensitySlider.hovered ? 1.04 : 1.0)
                        Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                    }

                    KCM.SettingStateBinding {
                        configObject: kcm.colorblindnessCorrectionSettings
                        settingName: "Intensity"
                        extraEnabledConditions: kcm.colorblindnessCorrectionSettings.colorblindnessCorrection
                    }
                }
            }
        }
    }

    // ==========================================
    // 2. Renk Önizlemesi
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Color Preview")
        font.weight: Font.DemiBold
        Layout.leftMargin: Kirigami.Units.smallSpacing
        visible: kcm.colorblindnessCorrectionSettings.colorblindnessCorrection
    }

    Rectangle {
        Layout.fillWidth: true
        radius: 12
        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        color: Kirigami.Theme.backgroundColor
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
        border.width: 1
        implicitHeight: previewCol.implicitHeight + Kirigami.Units.largeSpacing * 2
        visible: kcm.colorblindnessCorrectionSettings.colorblindnessCorrection

        ColumnLayout {
            id: previewCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.largeSpacing

            RowLayout {
                id: previewArea
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                spacing: Kirigami.Units.largeSpacing

                Repeater {
                    model: [
                        { name: i18nc("@title:group for color rectangles", "Reds:"), colors: ["#ef4444", "#f97316", "#eab308"] },
                        { name: i18nc("@title:group for color rectangles", "Greens:"), colors: ["#22c55e", "#10b981", "#14b8a6"] },
                        { name: i18nc("@title:group for color rectangles", "Blues:"), colors: ["#3b82f6", "#06b6d4", "#6366f1"] },
                        { name: i18nc("@title:group for color rectangles", "Purples:"), colors: ["#8b5cf6", "#a855f7", "#ec4899"] },
                    ]

                    delegate: ColumnLayout {
                        spacing: 6
                        Layout.alignment: Qt.AlignHCenter

                        QQC2.Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.name
                            font.weight: Font.DemiBold
                        }

                        RowLayout {
                            spacing: 4
                            Repeater {
                                model: modelData.colors
                                delegate: Rectangle {
                                    width: 36
                                    height: 36
                                    radius: 6
                                    color: modelData
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
