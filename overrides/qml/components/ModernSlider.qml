import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

QQC2.Slider {
    id: control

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

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitHandleWidth + leftPadding + rightPadding,
                            160)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitHandleHeight + topPadding + bottomPadding,
                             26)

    hoverEnabled: true

    background: Rectangle {
        x: control.leftPadding
        y: Math.round(control.topPadding + (control.availableHeight - height) / 2)
        implicitWidth: 200
        implicitHeight: 6
        width: control.availableWidth
        height: 6
        radius: 3
        color: Kirigami.Theme.alternateBackgroundColor

        Rectangle {
            width: Math.max(0, Math.min(parent.width, control.visualPosition * parent.width))
            height: parent.height
            radius: 3
            color: control.enabled ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor

            Behavior on color { enabled: control.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
        }
    }

    handle: Rectangle {
        x: Math.round(control.leftPadding + control.visualPosition * (control.availableWidth - width))
        y: Math.round(control.topPadding + (control.availableHeight - height) / 2)
        implicitWidth: 18
        implicitHeight: 18
        radius: 9
        color: Kirigami.Theme.backgroundColor
        border.color: control.pressed || control.hovered || control.visualFocus ? Kirigami.Theme.highlightColor : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2)
        border.width: control.pressed || control.hovered || control.visualFocus ? 2 : 1

        Rectangle {
            anchors.centerIn: parent
            width: parent.width + 6
            height: parent.height + 6
            radius: width / 2
            color: Kirigami.Theme.highlightColor
            opacity: control.pressed ? 0.25 : (control.hovered ? 0.12 : 0)
            z: -1
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }

        scale: control.pressed ? 1.08 : (control.hovered ? 1.04 : 1.0)
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { enabled: control.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
}
