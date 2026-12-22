/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as QtDialogs
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: root

    readonly property bool darkTheme: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property color roBlue: root.darkTheme ? "#7da2e8" : "#3059a6"
    readonly property color neutralSwatch: root.darkTheme ? "#4a4d52" : "#c6c8cc"
    readonly property real colorCircleSize: Kirigami.Units.iconSizes.medium
    readonly property string currentValue: kcm.roSecondarySettings.secondaryColor

    // Ro blue first, then the KDE accent colors without gray.
    readonly property var choices: [
        { color: "", name: i18nc("@option:radio accent color", "Default") },
        { color: "#e93a9a", name: i18nc("@option:radio accent color", "Pink") },
        { color: "#e93d58", name: i18nc("@option:radio accent color", "Red") },
        { color: "#e9643a", name: i18nc("@option:radio accent color", "Orange") },
        { color: "#e8cb2d", name: i18nc("@option:radio accent color", "Yellow") },
        { color: "#3dd425", name: i18nc("@option:radio accent color", "Green") },
        { color: "#00d3b8", name: i18nc("@option:radio accent color", "Teal") },
        { color: "#3daee9", name: i18nc("@option:radio accent color", "Blue") },
        { color: "#b875dc", name: i18nc("@option:radio accent color", "Lilac") },
        { color: "#926ee4", name: i18nc("@option:radio accent color", "Purple") }
    ]

    // The stored value is "accent", "off" or "r,g,b" (docs/RO-SETTINGS-PAGE.md).
    // The presets are "#rrggbb" strings; Qt.color() makes them colours (a string has
    // no .r and gave "NaN,NaN,NaN").
    function encode(value) {
        const color = typeof value === "string" ? Qt.color(value) : value;
        return Math.round(color.r * 255) + "," + Math.round(color.g * 255) + "," + Math.round(color.b * 255);
    }

    function decode(value) {
        const parts = String(value).split(",").map(Number);
        if (parts.length !== 3 || parts.some(part => !Number.isInteger(part) || part < 0 || part > 255)) {
            return null;
        }
        return Qt.rgba(parts[0] / 255, parts[1] / 255, parts[2] / 255, 1);
    }

    function harmonious(color) {
        const c = Qt.lighter(color, 1.0);
        const n = root.neutralSwatch;
        return Qt.rgba(n.r + (c.r - n.r) * 0.45, n.g + (c.g - n.g) * 0.45, n.b + (c.b - n.b) * 0.45, 1);
    }

    readonly property var presetValues: root.choices.map(choice => root.encode(choice.color === "" ? root.roBlue : choice.color))
    readonly property bool customSelected: root.currentValue !== "accent" && root.currentValue !== "off"
        && root.presetValues.indexOf(root.currentValue) === -1 && root.decode(root.currentValue) !== null

    Kirigami.FormLayout {
        // One line when there is room; wraps in a narrow window or at a high scale.
        Flow {
            readonly property int count: root.choices.length + 3

            Kirigami.FormData.label: i18nc("@label", "Secondary color:")
            Layout.fillWidth: true
            Layout.preferredWidth: count * root.colorCircleSize + (count - 1) * spacing
            Layout.maximumWidth: Layout.preferredWidth
            spacing: Kirigami.Units.smallSpacing

            KCM.SettingStateBinding {
                configObject: kcm.roSecondarySettings
                settingName: "secondaryColor"
            }

            SecondaryButton {
                value: "accent"
                swatch: root.harmonious(Kirigami.Theme.highlightColor)
                label: i18nc("@option:radio secondary color", "Follow the accent color")
            }
            SecondaryButton {
                value: "off"
                swatch: root.neutralSwatch
                label: i18nc("@option:radio secondary color", "Off")
            }
            Repeater {
                model: root.choices
                delegate: SecondaryButton {
                    required property var modelData
                    required property int index
                    value: root.presetValues[index]
                    swatch: root.harmonious(modelData.color === "" ? root.roBlue : modelData.color)
                    label: modelData.name
                }
            }
            SecondaryButton {
                id: customButton
                value: root.customSelected ? root.currentValue : ""
                selectedOverride: root.customSelected
                swatch: root.customSelected ? root.harmonious(root.decode(root.currentValue)) : "transparent"
                label: i18nc("@option:radio secondary color", "Custom color…")
                iconName: "color-picker"
                onClicked: {
                    colorDialog.selectedColor = root.customSelected ? root.decode(root.currentValue) : Kirigami.Theme.highlightColor;
                    colorDialog.open();
                }
            }
        }

        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.Wrap
            text: i18nc("@info", "The secondary color is used next to the accent color by the Ro style, widgets and system tray.")
            color: Kirigami.Theme.disabledTextColor
        }
    }

    QtDialogs.ColorDialog {
        id: colorDialog
        title: i18nc("@title:window", "Choose Secondary Color")
        onAccepted: kcm.roSecondarySettings.secondaryColor = root.encode(selectedColor)
    }

    component SecondaryButton: QQC2.AbstractButton {
        id: secondaryButton

        required property string value
        required property color swatch
        required property string label
        property string iconName: ""
        property bool selectedOverride: false
        readonly property bool selected: selectedOverride || (value !== "" && root.currentValue === value)
        readonly property bool lightSwatch: swatch.a > 0 && Kirigami.ColorUtils.brightnessForColor(swatch) === Kirigami.ColorUtils.Light

        implicitWidth: root.colorCircleSize
        implicitHeight: root.colorCircleSize
        Accessible.role: Accessible.RadioButton
        Accessible.name: label
        Accessible.checked: selected
        QQC2.ToolTip.text: label
        QQC2.ToolTip.visible: hovered
        QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
        hoverEnabled: true
        onClicked: {
            if (value !== "" && iconName === "") {
                kcm.roSecondarySettings.secondaryColor = value;
            }
        }

        background: Rectangle {
            radius: width / 2
            color: secondaryButton.swatch
            border.width: secondaryButton.selected || secondaryButton.visualFocus ? 2 : (secondaryButton.swatch.a === 0 ? 1 : 0)
            border.color: secondaryButton.swatch.a === 0 && !secondaryButton.selected ? Kirigami.Theme.disabledTextColor : Kirigami.Theme.textColor

            Rectangle {
                visible: secondaryButton.value === "off"
                anchors.centerIn: parent
                width: parent.width * 0.7
                height: 2
                rotation: -45
                color: Kirigami.Theme.textColor
                opacity: 0.6
            }
        }

        // A small centred mark; the icon must not fill the whole swatch.
        contentItem: Item {
            Kirigami.Icon {
                anchors.centerIn: parent
                width: Kirigami.Units.iconSizes.small
                height: width
                source: secondaryButton.iconName !== "" ? secondaryButton.iconName
                      : (secondaryButton.selected ? "object-select-symbolic" : "link-symbolic")
                color: secondaryButton.swatch.a === 0 ? Kirigami.Theme.textColor
                     : (secondaryButton.lightSwatch ? "#232629" : "#ffffff")
                isMask: secondaryButton.iconName === ""
                visible: secondaryButton.iconName !== "" || secondaryButton.selected || secondaryButton.value === "accent"
            }
        }
    }
}
