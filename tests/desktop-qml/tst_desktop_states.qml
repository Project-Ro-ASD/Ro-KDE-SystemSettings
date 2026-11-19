// SPDX-License-Identifier: GPL-3.0-or-later
// Requires the review RCC preloaded; deliberately fails with stock controls.
import QtQuick
import org.kde.desktop as Desktop
import "../qml" as Checks
Item {
    id: surface
    width: 600
    height: 240
    Desktop.RadioButton { id: radioControl; x: 20; y: 20; text: "Ro"; autoExclusive: false }
    Desktop.Slider { id: sliderControl; x: 20; y: 100; width: 220; value: 0.5 }
    Item { id: sink; x: 580; y: 220; width: 1; height: 1; focus: true }
    Checks.ControlStateCase {
        name: "RoDesktopControlStates"
        surface: surface; radio: radioControl; slider: sliderControl; focusSink: sink
        desktopStyle: true
        function initTestCase() {
            verify(slider.handle.handleDiameter === 18,
                   "Ro Slider resource not active; do not run payload assertions against stock controls")
            verify(radio.indicator.children.length > 0 && radio.indicator.children[0].radius === 10
                   && radio.indicator.children[0].children.length > 0
                   && radio.indicator.children[0].children[0].radius === 4,
                   "Ro RadioButton resource not active")
        }
    }
}
