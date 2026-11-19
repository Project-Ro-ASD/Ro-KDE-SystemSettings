// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import "../../overrides/qml/components" as Ro
Item {
    id: surface
    width: 600
    height: 240
    Ro.ModernRadioButton { id: radioControl; x: 20; y: 20; text: "Ro"; autoExclusive: false }
    Ro.ModernSlider { id: sliderControl; x: 20; y: 100; width: 220; value: 0.5 }
    Item { id: sink; x: 580; y: 220; width: 1; height: 1; focus: true }
    ControlStateCase { surface: surface; radio: radioControl; slider: sliderControl; focusSink: sink }
}
