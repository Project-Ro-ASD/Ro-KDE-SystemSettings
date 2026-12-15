/*
    SPDX-FileCopyrightText: 2026 Project Ro KDE
    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls
import org.kde.kwindowsystem

ColumnLayout {
    id: root
    spacing: Kirigami.Units.largeSpacing
    Layout.fillWidth: true

    QQC2.ButtonGroup {
        id: effectGroup
    }

    // ==========================================
    // 1. Yakınlaştırma Modu
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Zoom Mode")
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
        implicitHeight: modeCol.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: modeCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Option 1: Tam ekran
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check, enable zoom effect", "Full Screen Zoom")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Magnifies the whole screen around the mouse pointer")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.RadioButton {
                    id: zoomRadio
                    QQC2.ButtonGroup.group: effectGroup
                    checked: kcm.zoomMagnifierSettings.zoom
                    onToggled: {
                        kcm.zoomMagnifierSettings.zoom = true;
                        kcm.zoomMagnifierSettings.magnifier = false;
                    }
                    indicator: Rectangle {
                        implicitWidth: 20
                        implicitHeight: 20
                        radius: 10
                        color: zoomRadio.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
                        border.color: zoomRadio.checked ? Kirigami.Theme.highlightColor : (zoomRadio.hovered ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor)
                        border.width: zoomRadio.checked ? 0 : 1.5

                        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: Kirigami.Theme.highlightedTextColor
                            opacity: zoomRadio.checked ? 1.0 : 0.0
                            scale: zoomRadio.checked ? 1.0 : 0.3

                            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            }

            // Option 2: Bölgeyi büyüt
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Magnify Area (Magnifier)")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Magnifies the area around the pointer like a magnifying glass")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.RadioButton {
                    id: magnifierRadio
                    QQC2.ButtonGroup.group: effectGroup
                    checked: kcm.zoomMagnifierSettings.magnifier
                    onToggled: {
                        kcm.zoomMagnifierSettings.zoom = false;
                        kcm.zoomMagnifierSettings.magnifier = true;
                    }
                    indicator: Rectangle {
                        implicitWidth: 20
                        implicitHeight: 20
                        radius: 10
                        color: magnifierRadio.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
                        border.color: magnifierRadio.checked ? Kirigami.Theme.highlightColor : (magnifierRadio.hovered ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor)
                        border.width: magnifierRadio.checked ? 0 : 1.5

                        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: Kirigami.Theme.highlightedTextColor
                            opacity: magnifierRadio.checked ? 1.0 : 0.0
                            scale: magnifierRadio.checked ? 1.0 : 0.3

                            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            }

            // Option 3: Devre dışı
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@item:inlistbox", "Disabled")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Turns the zoom and magnifier effects off")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.RadioButton {
                    id: disabledRadio
                    QQC2.ButtonGroup.group: effectGroup
                    checked: !(kcm.zoomMagnifierSettings.zoom || kcm.zoomMagnifierSettings.magnifier)
                    onToggled: {
                        kcm.zoomMagnifierSettings.zoom = false;
                        kcm.zoomMagnifierSettings.magnifier = false;
                    }
                    indicator: Rectangle {
                        implicitWidth: 20
                        implicitHeight: 20
                        radius: 10
                        color: disabledRadio.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
                        border.color: disabledRadio.checked ? Kirigami.Theme.highlightColor : (disabledRadio.hovered ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor)
                        border.width: disabledRadio.checked ? 0 : 1.5

                        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: Kirigami.Theme.highlightedTextColor
                            opacity: disabledRadio.checked ? 1.0 : 0.0
                            scale: disabledRadio.checked ? 1.0 : 0.3

                            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
                        }
                    }
                }
            }
        }
    }

    // ==========================================
    // 2. Yakınlaştırma Seçenekleri
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Zoom Options")
        font.weight: Font.DemiBold
        Layout.leftMargin: Kirigami.Units.smallSpacing
        visible: kcm.zoomMagnifierSettings.zoom || kcm.zoomMagnifierSettings.magnifier
    }

    Rectangle {
        Layout.fillWidth: true
        radius: 12
        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        color: Kirigami.Theme.backgroundColor
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
        border.width: 1
        implicitHeight: optionsCol.implicitHeight + Kirigami.Units.largeSpacing * 2
        visible: kcm.zoomMagnifierSettings.zoom || kcm.zoomMagnifierSettings.magnifier

        ColumnLayout {
            id: optionsCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Row 1: Yakınlaştırma çarpanı
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label:spinbox", "Zoom factor:")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Sets the base magnification factor (1.05x - 4.00x)")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.SpinBox {
                    id: sharedZoomFactorSpinBox
                    from: 21
                    to: 80
                    stepSize: 1
                    value: Math.round(kcm.zoomMagnifierSettings.sharedZoomFactor * 20)
                    textFromValue: (val, loc) => (val / 20).toLocaleString(loc, 'f', 2) + "x"
                    valueFromText: (txt, loc) => Math.round(Number.fromLocaleString(loc, txt.replace("x", "")) * 20)
                    onValueModified: kcm.zoomMagnifierSettings.sharedZoomFactor = value / 20

                    KCM.SettingStateBinding {
                        configObject: kcm.zoomMagnifierSettings
                        settingName: "SharedZoomFactor"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            }

            // Row 2: İşaretçi izlemesi
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label:listbox", "Pointer Tracking")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("How the zoomed area follows the mouse pointer")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.ComboBox {
                    id: mouseTrackingCombo
                    model: [
                        { title: i18nc("@item:inlistbox", "Proportional"), settingIndex: 0 },
                        { title: i18nc("@item:inlistbox", "Centered"), settingIndex: 1 },
                        { title: i18nc("@item:inlistbox", "Centered (Strict)"), settingIndex: 4 },
                        { title: i18nc("@item:inlistbox", "Push"), settingIndex: 2 },
                        { title: i18nc("@item:inlistbox", "Disabled"), settingIndex: 3 }
                    ]
                    textRole: "title"
                    currentIndex: model.findIndex(m => m.settingIndex === kcm.zoomMagnifierSettings.zoomMouseTracking)
                    onActivated: index => kcm.zoomMagnifierSettings.zoomMouseTracking = model[index].settingIndex

                    KCM.SettingStateBinding {
                        configObject: kcm.zoomMagnifierSettings
                        settingName: "ZoomMouseTracking"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            }

            // Row 3: Piksel ızgarası düzeyi
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label:spinbox", "Pixel Grid Zoom Level")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Show pixel grid lines from this zoom level on")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.SpinBox {
                    id: zoomPixelGridSpinBox
                    from: 0
                    to: 10000
                    stepSize: 100
                    value: Math.round(kcm.zoomMagnifierSettings.zoomPixelGridZoom * 100)
                    textFromValue: (val, loc) => (val / 100).toLocaleString(loc, 'f', 2)
                    valueFromText: (txt, loc) => Math.round(Number.fromLocaleString(loc, txt) * 100)
                    onValueModified: kcm.zoomMagnifierSettings.zoomPixelGridZoom = value / 100

                    KCM.SettingStateBinding {
                        configObject: kcm.zoomMagnifierSettings
                        settingName: "ZoomPixelGridZoom"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            }

            // Row 4: Ekran içeriğini keskinleştir
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Sharpen Screen Content")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Apply a filter that keeps pixels sharp when zoomed in")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.zoomMagnifierSettings.zoomUsePatternUpscaler
                    onToggled: kcm.zoomMagnifierSettings.zoomUsePatternUpscaler = checked

                    KCM.SettingStateBinding {
                        configObject: kcm.zoomMagnifierSettings
                        settingName: "ZoomUsePatternUpscaler"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            }

            // Row 5: Metin imlecini izle
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Follow Text Cursor")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Move the zoomed area to the text cursor while typing")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.zoomMagnifierSettings.zoomEnableTextCaretTracking
                    onToggled: kcm.zoomMagnifierSettings.zoomEnableTextCaretTracking = checked

                    KCM.SettingStateBinding {
                        configObject: kcm.zoomMagnifierSettings
                        settingName: "ZoomEnableTextCaretTracking"
                    }
                }
            }

            // Büyüteç boyutları (sadece büyüteç etkinse)
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.zoomMagnifierSettings.magnifier
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.zoomMagnifierSettings.magnifier

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label:spinbox", "Magnifier Width")
                        font.weight: Font.DemiBold
                    }
                }

                QQC2.SpinBox {
                    from: 100
                    to: 2000
                    stepSize: 10
                    value: kcm.zoomMagnifierSettings.magnifierWidth
                    textFromValue: val => val + " px"
                    onValueModified: kcm.zoomMagnifierSettings.magnifierWidth = value

                    KCM.SettingStateBinding {
                        configObject: kcm.zoomMagnifierSettings
                        settingName: "MagnifierWidth"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.zoomMagnifierSettings.magnifier
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.zoomMagnifierSettings.magnifier

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label:spinbox", "Magnifier Height")
                        font.weight: Font.DemiBold
                    }
                }

                QQC2.SpinBox {
                    from: 100
                    to: 2000
                    stepSize: 10
                    value: kcm.zoomMagnifierSettings.magnifierHeight
                    textFromValue: val => val + " px"
                    onValueModified: kcm.zoomMagnifierSettings.magnifierHeight = value

                    KCM.SettingStateBinding {
                        configObject: kcm.zoomMagnifierSettings
                        settingName: "MagnifierHeight"
                    }
                }
            }
        }
    }

    // ==========================================
    // 3. Kısayollar ve Sarma Eylemleri
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Shortcuts and Scroll Actions")
        font.weight: Font.DemiBold
        Layout.leftMargin: Kirigami.Units.smallSpacing
        visible: kcm.zoomMagnifierSettings.zoom || kcm.zoomMagnifierSettings.magnifier
    }

    Rectangle {
        Layout.fillWidth: true
        radius: 12
        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        color: Kirigami.Theme.backgroundColor
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
        border.width: 1
        implicitHeight: shortcutCol.implicitHeight + Kirigami.Units.largeSpacing * 2
        visible: kcm.zoomMagnifierSettings.zoom || kcm.zoomMagnifierSettings.magnifier

        ColumnLayout {
            id: shortcutCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label", "Scroll gesture modifier keys:")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Zoom by scrolling the mouse wheel while holding a modifier key")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                KQuickControls.KeySequenceItem {
                    id: zoomPointerAxisGestureModifiersBox
                    keySequence: kcm.zoomMagnifierSettings.zoomPointerAxisGestureModifiers
                    onKeySequenceModified: kcm.zoomMagnifierSettings.zoomPointerAxisGestureModifiers = keySequence
                    patterns: KQuickControls.ShortcutPattern.Modifier
                    multiKeyShortcutsAllowed: false

                    Connections {
                        target: kcm.zoomMagnifierSettings
                        function onZoomPointerAxisGestureModifiersChanged() {
                            zoomPointerAxisGestureModifiersBox.keySequence = kcm.zoomMagnifierSettings.zoomPointerAxisGestureModifiers;
                        }
                    }

                    KCM.SettingStateBinding {
                        configObject: kcm.zoomMagnifierSettings
                        settingName: "ZoomPointerAxisGestureModifiers"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@action:button", "Keyboard Shortcuts")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Assign keys to control zoom and magnification from the keyboard")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Button {
                    text: i18nc("@action:button", "Configure Shortcuts…")
                    icon.name: "preferences-desktop-keyboard-shortcut"
                    onClicked: kcm.configureZoomMagnifyShortcuts()
                }
            }
        }
    }
}
