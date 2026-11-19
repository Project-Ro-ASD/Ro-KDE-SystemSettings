// SPDX-License-Identifier: GPL-3.0-or-later
// Shared offscreen control-state checks; fixtures choose the actual controls.
import QtQuick
import QtTest
import org.kde.kirigami as Kirigami

TestCase {
    required property Item surface
    required property var radio
    required property var slider
    required property Item focusSink
    property bool desktopStyle: false
    property bool desktopRadio: desktopStyle
    property bool desktopSlider: desktopStyle

    name: "RoControlStates"
    when: windowShown

    function rows() {
        return [{tag: "radio-light", radio: true, dark: false},
                {tag: "radio-dark", radio: true, dark: true},
                {tag: "slider-light", radio: false, dark: false},
                {tag: "slider-dark", radio: false, dark: true}]
    }
    function radioShape() { return desktopRadio ? radio.indicator.children[0] : radio.indicator }
    function control(data) { return data.radio ? radio : slider }
    function palette(target, dark, accent) {
        target.Kirigami.Theme.inherit = false
        target.Kirigami.Theme.backgroundColor = dark ? "#20242b" : "#ffffff"
        target.Kirigami.Theme.textColor = dark ? "#eff2f6" : "#18212b"
        target.Kirigami.Theme.highlightColor = accent
        target.Kirigami.Theme.highlightedTextColor = "#ffffff"
        target.Kirigami.Theme.disabledTextColor = dark ? "#9098a4" : "#6b7280"
        target.Kirigami.Theme.alternateBackgroundColor = dark ? "#303640" : "#e5e7eb"
    }
    function settle() { wait(Kirigami.Units.shortDuration + 60) }
    function init() {
        radio.enabled = true
        radio.checked = false
        slider.enabled = true
        slider.value = 0.5
        focusSink.forceActiveFocus()
        mouseMove(surface, 590, 230)
    }
    function test_keyboard_focus_data() {
        const result = rows()
        for (const row of rows()) {
            if (row.radio) result.push({tag: row.tag + "-unchecked", radio: true, dark: row.dark, checked: false})
        }
        return result
    }
    function test_keyboard_focus(data) {
        const target = control(data)
        palette(target, data.dark, "#315aa8")
        if (data.radio) radio.checked = data.checked !== false
        settle()
        const normal = grabImage(surface)
        target.forceActiveFocus(Qt.TabFocusReason)
        tryCompare(target, "visualFocus", true)
        settle()
        verify(!grabImage(surface).equals(normal), "Keyboard focus must change visible rendering")
    }
    function test_hover_data() { return rows() }
    function test_hover(data) {
        const target = control(data)
        palette(target, data.dark, "#315aa8")
        mouseMove(target, target.width / 2, target.height / 2)
        tryCompare(target, "hovered", true)
        const shape = data.radio ? radioShape() : slider.handle
        tryCompare(shape.border, "color", target.Kirigami.Theme.highlightColor)
    }
    function test_disabled_data() { return rows() }
    function test_disabled(data) {
        const target = control(data)
        palette(target, data.dark, "#315aa8")
        settle()
        const normal = grabImage(surface)
        target.enabled = false
        settle()
        verify(!grabImage(surface).equals(normal), "Disabled state must change visible rendering")
        mouseClick(target, target.width * .8, target.height / 2)
        keyClick(data.radio ? Qt.Key_Space : Qt.Key_Right)
        if (data.radio) compare(radio.checked, false)
        else compare(slider.value, .5)
    }
    function test_live_palette_data() { return rows() }
    function test_live_palette(data) {
        const target = control(data)
        palette(target, data.dark, "#315aa8")
        palette(target, !data.dark, "#a467d5")
        if (data.radio) {
            radio.checked = true
            tryCompare(radioShape(), "color", target.Kirigami.Theme.highlightColor)
            compare(radioShape().children[0].color, target.Kirigami.Theme.highlightedTextColor)
        } else {
            compare(slider.handle.color, target.Kirigami.Theme.backgroundColor)
            tryCompare(desktopSlider ? slider.background.children[0].children[0] : slider.background.children[0], "color", target.Kirigami.Theme.highlightColor)
        }
    }
}
