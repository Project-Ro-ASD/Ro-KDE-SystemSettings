import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

QQC2.AbstractButton {
    id: root

    // Ro: colours animate only once the theme has its real palette and the user has
    // touched the control. A new page gets its Kirigami colours a few frames after it
    // is created (all #000000 until then); animating that change painted black pills
    // while the page opened (GitHub #48).
    property bool __touched: false
    onHoveredChanged: __touched = true
    onDownChanged: __touched = true
    onEnabledChanged: __touched = true
    readonly property bool __animateColors: __touched
        && !Qt.colorEqual(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor)

    property string symbol: "<"
    property string tooltip: ""

    implicitWidth: 30
    implicitHeight: 30

    hoverEnabled: true
    Accessible.name: tooltip

    QQC2.ToolTip.visible: hovered && tooltip !== ""
    QQC2.ToolTip.text: tooltip
    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay

    background: Rectangle {
        implicitWidth: 30
        implicitHeight: 30
        radius: 8
        color: !root.enabled ? "transparent" : root.down ? root.palette.mid
              : root.hovered ? root.palette.base : root.palette.button
        border.color: root.visualFocus ? root.palette.highlight : root.palette.mid
        border.width: root.visualFocus ? 2 : 1

        Behavior on color {
            enabled: root.__animateColors
            ColorAnimation { duration: Kirigami.Units.shortDuration }
        }
        Behavior on border.color {
            enabled: root.__animateColors
            ColorAnimation { duration: Kirigami.Units.shortDuration }
        }
    }

    contentItem: Text {
        text: root.symbol
        font.pixelSize: 15
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: root.palette.buttonText
        opacity: root.enabled ? 0.95 : 0.3
    }
}
