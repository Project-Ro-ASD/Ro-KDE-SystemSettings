// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import org.kde.kirigami as Kirigami
import "../../overrides/qml/components" as Ro

Item {
    width: 600
    height: 300
    id: surface
    Kirigami.Theme.inherit: false
    Kirigami.Theme.backgroundColor: "#ffffff"
    Kirigami.Theme.textColor: "#18212b"
    Kirigami.Theme.highlightColor: "#315aa8"
    Kirigami.Theme.highlightedTextColor: "#ffffff"
    Kirigami.Theme.disabledTextColor: "#6b7280"
    Kirigami.Theme.alternateBackgroundColor: "#e5e7eb"

    Ro.ModernRadioButton { id: radio; x: 20; y: 20; text: "Ro" }
    Ro.ModernSlider { id: slider; x: 20; y: 90; width: 220; value: 0.5 }

    TestCase {
        name: "RoPalette"
        when: windowShown

        function test_theme_switch_and_accent() {
            radio.checked = false
            for (const control of [radio, slider]) {
                control.Kirigami.Theme.inherit = false
                control.Kirigami.Theme.backgroundColor = "#20242b"
                control.Kirigami.Theme.textColor = "#eff2f6"
                control.Kirigami.Theme.highlightColor = "#a467d5"
            }
            tryCompare(radio.indicator, "color", radio.Kirigami.Theme.backgroundColor)
            compare(slider.handle.color, slider.Kirigami.Theme.backgroundColor)
            radio.checked = true
            tryCompare(radio.indicator, "color", radio.Kirigami.Theme.highlightColor)
            compare(radio.indicator.children[0].color, radio.Kirigami.Theme.highlightedTextColor)
            tryCompare(slider.background.children[0], "color", slider.Kirigami.Theme.highlightColor)
        }

        function test_slider_disabled_and_geometry() {
            compare(slider.handle.implicitWidth, 18)
            compare(slider.handle.radius, 9)
            compare(radio.indicator.radius, 10)
            slider.enabled = false
            tryCompare(slider.background.children[0], "color", slider.Kirigami.Theme.disabledTextColor)
            slider.enabled = true
            slider.forceActiveFocus()
            verify(slider.activeFocus)
            const before = slider.value
            keyClick(Qt.Key_Right)
            verify(slider.value > before)
        }
    }
}
