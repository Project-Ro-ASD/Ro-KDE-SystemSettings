/*
    SPDX-License-Identifier: LGPL-3.0-only OR GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.Slider {
    id: controlRoot

    // Ro: colours animate only once the theme has its real palette and the user has
    // touched the control. A new page gets its Kirigami colours a few frames after it
    // is created (all #000000 until then); animating that change painted black pills
    // while the page opened (GitHub #48).
    property bool __touched: false
    onHoveredChanged: __touched = true
    onPressedChanged: __touched = true
    onVisualFocusChanged: __touched = true
    onEnabledChanged: __touched = true
    readonly property bool __animateColors: __touched
        && !Qt.colorEqual(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor)

    Kirigami.Theme.colorSet: Kirigami.Theme.Button

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding,
                            160)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             26)

    baselineOffset: background ? background.y + background.baselineOffset : 0

    hoverEnabled: true

    snapMode: T.Slider.SnapOnRelease

    handle: Rectangle {
        id: sliderHandle
        readonly property real handleDiameter: 18
        width: handleDiameter
        height: handleDiameter
        radius: handleDiameter / 2

        x: controlRoot.orientation === Qt.Horizontal
            ? Math.round(controlRoot.leftPadding + controlRoot.visualPosition * (controlRoot.availableWidth - width))
            : Math.round(controlRoot.leftPadding + (controlRoot.availableWidth - width) / 2)
        y: controlRoot.orientation === Qt.Horizontal
            ? Math.round(controlRoot.topPadding + (controlRoot.availableHeight - height) / 2)
            : Math.round(controlRoot.topPadding + (1.0 - controlRoot.visualPosition) * (controlRoot.availableHeight - height))

        color: Kirigami.Theme.backgroundColor
        border.color: controlRoot.pressed || controlRoot.hovered || controlRoot.visualFocus ? Kirigami.Theme.highlightColor : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2)
        border.width: controlRoot.pressed || controlRoot.hovered || controlRoot.visualFocus ? 2 : 1

        // Yumuşak gölge / vurgu efekti
        Rectangle {
            anchors.centerIn: parent
            width: parent.width + 6
            height: parent.height + 6
            radius: width / 2
            color: Kirigami.Theme.highlightColor
            opacity: controlRoot.pressed ? 0.25 : (controlRoot.hovered ? 0.12 : 0)
            z: -1
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }

        scale: controlRoot.pressed ? 1.08 : (controlRoot.hovered ? 1.04 : 1.0)
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutQuad } }
        Behavior on border.color { enabled: controlRoot.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }

    background: Item {
        id: bgItem
        implicitWidth: controlRoot.orientation === Qt.Horizontal ? 200 : 26
        implicitHeight: controlRoot.orientation === Qt.Horizontal ? 26 : 200

        readonly property real trackThickness: 6
        readonly property real trackRadius: trackThickness / 2

        // Yatay Parça (Horizontal Track)
        Rectangle {
            visible: controlRoot.orientation === Qt.Horizontal
            anchors.centerIn: parent
            width: parent.width
            height: bgItem.trackThickness
            radius: bgItem.trackRadius
            color: Kirigami.Theme.alternateBackgroundColor

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(0, Math.min(parent.width, controlRoot.visualPosition * parent.width))
                radius: bgItem.trackRadius
                color: controlRoot.enabled ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor

                Behavior on color { enabled: controlRoot.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
            }
        }

        // Dikey Parça (Vertical Track)
        Rectangle {
            visible: controlRoot.orientation === Qt.Vertical
            anchors.centerIn: parent
            width: bgItem.trackThickness
            height: parent.height
            radius: bgItem.trackRadius
            color: Kirigami.Theme.alternateBackgroundColor

            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: Math.max(0, Math.min(parent.height, (1.0 - controlRoot.visualPosition) * parent.height))
                radius: bgItem.trackRadius
                color: controlRoot.enabled ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor

                Behavior on color { enabled: controlRoot.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
            }
        }

        // Tik işaretleri: Kirigami.StyleHints.tickMarkStepSize (qqc2-desktop-style 3fe0986).
        // Adım 0 veya daha küçükse (varsayılan) çizilmez.
        readonly property real tickStep: controlRoot.Kirigami.StyleHints.tickMarkStepSize
        readonly property int tickCount: (tickStep > 0 && controlRoot.stepSize > 0 && controlRoot.to > controlRoot.from)
            ? Math.min(Math.floor((controlRoot.to - controlRoot.from) / tickStep + 0.000001) + 1, 201)
            : 0

        Repeater {
            model: bgItem.tickCount
            delegate: Rectangle {
                required property int index

                readonly property real fraction: Math.min(1, index * bgItem.tickStep / (controlRoot.to - controlRoot.from))
                readonly property real visualFraction: controlRoot.orientation === Qt.Horizontal && controlRoot.mirrored ? 1 - fraction : fraction
                readonly property real handleSize: 18

                implicitWidth: 1
                implicitHeight: 4
                width: controlRoot.orientation === Qt.Horizontal ? 1 : 4
                height: controlRoot.orientation === Qt.Horizontal ? 4 : 1
                x: controlRoot.orientation === Qt.Horizontal
                    ? Math.round(controlRoot.leftPadding + handleSize / 2 + visualFraction * (controlRoot.availableWidth - handleSize))
                    : Math.round(bgItem.width / 2 + bgItem.trackThickness / 2 + 3)
                y: controlRoot.orientation === Qt.Horizontal
                    ? Math.round(bgItem.height / 2 + bgItem.trackThickness / 2 + 3)
                    : Math.round(controlRoot.topPadding + handleSize / 2 + (1.0 - visualFraction) * (controlRoot.availableHeight - handleSize))
                color: Kirigami.Theme.textColor
                opacity: controlRoot.enabled ? 0.4 : 0.2
            }
        }

        // Mouse tekerleği ile ayarlama desteği
        MouseArea {
            property int wheelDelta: 0
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: wheel => {
                const lastValue = controlRoot.value
                const delta = (wheel.angleDelta.y || -wheel.angleDelta.x) * (wheel.inverted ? -1 : 1)
                wheelDelta += delta
                while (wheelDelta >= 120) {
                    wheelDelta -= 120
                    controlRoot.increase()
                }
                while (wheelDelta <= -120) {
                    wheelDelta += 120
                    controlRoot.decrease()
                }
                if (lastValue !== controlRoot.value) {
                    controlRoot.moved()
                }
            }
        }
    }
}
