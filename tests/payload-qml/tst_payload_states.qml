// SPDX-License-Identifier: GPL-3.0-or-later
// Explicit file loading tests the intended payload, NOT its integration in KDE.
import QtQuick
import "../../overrides/qml/components" as Ro
import "../../overrides/qml/desktop" as Payload
import "../qml" as Checks
Item {
    id: surface
    width: 600
    height: 240
    Ro.ModernRadioButton { id: radioControl; x: 20; y: 20; text: "Ro"; autoExclusive: false }
    Payload.Slider { id: sliderControl; x: 20; y: 100; width: 220; value: 0.5 }
    Item { id: sink; x: 580; y: 220; width: 1; height: 1; focus: true }
    Checks.ControlStateCase {
        name: "RoPayloadControlStates"
        surface: surface; radio: radioControl; slider: sliderControl; focusSink: sink
        desktopSlider: true
        function test_slider_source_identity() { compare(slider.handle.handleDiameter, 18) }
    }
}
