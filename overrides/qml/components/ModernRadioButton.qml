import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

QQC2.RadioButton {
    id: control

    // Ro: colours animate only once the theme has its real palette and the user has
    // touched the control. A new page gets its Kirigami colours a few frames after it
    // is created (all #000000 until then); animating that change painted black pills
    // while the page opened (GitHub #48).
    property bool __touched: false
    onHoveredChanged: __touched = true
    onDownChanged: __touched = true
    onCheckedChanged: __touched = true
    onVisualFocusChanged: __touched = true
    onEnabledChanged: __touched = true
    readonly property bool __animateColors: __touched
        && !Qt.colorEqual(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor)

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding,
                            implicitIndicatorWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    spacing: Kirigami.Units.smallSpacing
    hoverEnabled: true

    indicator: Rectangle {
        implicitWidth: 20
        implicitHeight: 20
        x: control.leftPadding
        y: Math.round(control.topPadding + (control.availableHeight - height) / 2)
        radius: 10
        color: control.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
        border.color: control.visualFocus && control.checked ? Kirigami.Theme.highlightedTextColor
                      : (control.checked || control.hovered || control.visualFocus ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor)
        border.width: control.visualFocus ? 2 : (control.checked ? 0 : 1.5)

        Behavior on color { enabled: control.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { enabled: control.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }

        // Saf beyaz iç nokta (siyah nokta yerine modern görünüm)
        Rectangle {
            anchors.centerIn: parent
            width: 8
            height: 8
            radius: 4
            color: Kirigami.Theme.highlightedTextColor
            opacity: control.checked ? 1.0 : 0.0
            scale: control.checked ? 1.0 : 0.3

            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
        }
    }
}
