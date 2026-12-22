/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

// Run by tests/test-button-label.py: RoButton.qml and RoToolButton.qml are copies
// of overrides/qml/desktop/Button.qml and ToolButton.qml.
import QtQuick
import QtQuick.Layouts
import QtTest
import org.kde.kirigami as Kirigami

Item {
    id: scene
    width: 600
    height: 400

    Column {
        RoButton { id: explicitButton; text: "&Apply"; icon.name: "dialog-ok"; property int hits: 0; onClicked: hits++ }
        RoButton { id: ampersandButton; text: "Read && Write"; property int hits: 0; onClicked: hits++ }
        RoButton { id: plainButton; text: "Search"; property int hits: 0; onClicked: hits++ }
        RoButton { id: untouchedButton; text: "Untouched" }
        RoButton { id: defaultButton; text: "Default"; highlighted: true }
        RoButton { id: disabledButton; text: "Disabled"; enabled: false }
        RoToolButton { id: toolButton; text: "&Tools"; property int hits: 0; onClicked: hits++ }
        RoToolButton { id: menuButton; text: "Menu"; Accessible.role: Accessible.ButtonMenu }
        RoToolButton { id: disabledTool; text: "Off"; Accessible.role: Accessible.ButtonMenu; enabled: false }
        RoComboBox { id: combo; model: ["Image", "Color"] }
        RoComboBox { id: disabledCombo; model: ["Image", "Color"]; enabled: false }
        RoButton { id: iconButton; text: "Copy"; icon.name: "edit-copy" }
        RoButton { id: textButton; text: "Copy" }
        RoToolButton { id: iconOnlyTool; text: "Copy"; icon.name: "edit-copy"; icon.width: 48; icon.height: 48; display: RoToolButton.IconOnly }
        // A narrowing layout, as DialogButtonBox does; must not loop on "width".
        RowLayout {
            width: 80
            RoButton { Layout.fillWidth: true; text: "&Cancel the long operation" }
            RoButton { Layout.fillWidth: true; text: "&OK" }
        }
    }

    TextMetrics {
        id: applyMetrics
        font: explicitButton.font
        text: "Apply"
    }

    TestCase {
        name: "ButtonLabel"
        when: windowShown

        function letter(sequence) {
            return String(sequence).replace(/^Alt\+/, "");
        }

        function press(button) {
            const key = letter(button.Kirigami.MnemonicData.sequence);
            verify(key.length === 1, "no mnemonic for " + button.text + ": " + button.Kirigami.MnemonicData.sequence);
            keyClick(key.charCodeAt(0), Qt.AltModifier);
        }

        function test_colorAnimationsWaitForTouch() {
            // GitHub #48: a fresh control must not animate its first palette change.
            verify(!untouchedButton.__animateColors);
            // Pressing touches the control (hover depends on the platform's hover setting).
            mousePress(untouchedButton);
            tryVerify(() => untouchedButton.down);
            mouseRelease(untouchedButton);
            verify(untouchedButton.__animateColors);
        }

        function test_labelText() {
            // IconLabel parses the mnemonic itself; the text must reach it unchanged.
            compare(explicitButton.contentItem.text, "&Apply");
            compare(ampersandButton.contentItem.text, "Read && Write");
            compare(toolButton.contentItem.text, "&Tools");
            // With an icon beside it the label still gets the full text width (the
            // icon itself is not drawn where no icon theme is installed, e.g. CI).
            verify(explicitButton.contentItem.implicitWidth >= applyMetrics.advanceWidth,
                   explicitButton.contentItem.implicitWidth + " < " + applyMetrics.advanceWidth);
            // Whole pixels: a layout never gives the button less than its text needs.
            compare(explicitButton.implicitWidth, Math.ceil(explicitButton.implicitWidth));
        }

        function iconOf(button) {
            return Array.from(button.contentItem.children).find(child => child.hasOwnProperty("isMask"));
        }

        function test_icon() {
            // A plain icon name follows the text colour through the colour scheme, not as a mask.
            const icon = iconOf(iconButton);
            verify(icon.visible);
            compare(icon.source, "edit-copy");
            verify(!icon.isMask);
            compare(icon.color, iconButton.Kirigami.Theme.textColor);
            verify(!iconOf(textButton).visible);
            // Room for the icon and the gap; the icon does not cover the text.
            compare(iconButton.contentItem.implicitWidth, textButton.contentItem.implicitWidth + iconButton.icon.width + iconButton.spacing);
            verify(icon.x >= 0 && icon.x + icon.width + iconButton.spacing <= iconButton.contentItem.width);
            // Icon only: as large as the icon asks for.
            verify(iconOnlyTool.implicitHeight >= 48 && iconOnlyTool.contentItem.implicitWidth === 48);
        }

        function test_shortcuts() {
            press(explicitButton);
            tryCompare(explicitButton, "hits", 1);
            press(ampersandButton);
            tryCompare(ampersandButton, "hits", 1);
            press(plainButton);
            tryCompare(plainButton, "hits", 1);
            press(toolButton);
            tryCompare(toolButton, "hits", 1);
        }

        function test_comboBoxTextColor() {
            // An enabled, non-editable combo box must not look disabled. Its text field is
            // disabled, and KDE's theme gives a disabled item other colours (Kirigami's
            // built-in theme used here does not): simulate that.
            combo.contentItem.Kirigami.Theme.inherit = false;
            combo.contentItem.Kirigami.Theme.textColor = "#ff0000";
            compare(combo.contentItem.color, combo.Kirigami.Theme.textColor);
            compare(disabledCombo.contentItem.color, disabledCombo.Kirigami.Theme.disabledTextColor);
        }

        function test_colors() {
            compare(plainButton.contentItem.color, plainButton.Kirigami.Theme.textColor);
            // The background animates its colour; wait for it to settle.
            tryVerify(() => Qt.colorEqual(plainButton.background.color, plainButton.Kirigami.Theme.backgroundColor));
            compare(defaultButton.contentItem.color, defaultButton.Kirigami.Theme.highlightedTextColor);
            tryVerify(() => Qt.colorEqual(defaultButton.background.color, defaultButton.Kirigami.Theme.highlightColor));
            compare(disabledButton.contentItem.color, disabledButton.Kirigami.Theme.disabledTextColor);
            compare(toolButton.contentItem.color, toolButton.Kirigami.Theme.textColor);
            compare(menuButton.indicator.color, menuButton.Kirigami.Theme.textColor);
            compare(disabledTool.indicator.color, disabledTool.Kirigami.Theme.disabledTextColor);
        }
    }
}
