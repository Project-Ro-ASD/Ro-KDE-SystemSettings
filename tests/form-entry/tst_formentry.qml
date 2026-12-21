/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

// Run by tests/test-form-entry.py: RoFormGroup, RoFormEntry and RoRadioButton are
// copies of the files under overrides/qml. The form mirrors the Proxy page (kcm_proxy):
// radio buttons as contentItem, no entry title.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtTest
import org.kde.kirigami as Kirigami
import org.kde.kirigami.forms.private.templates as FT

Item {
    id: scene
    width: 1200
    height: 700

    FT.Form {
        id: form
        width: parent.width
        RoFormGroup {
            id: group
            RoFormEntry { contentItem: RoRadioButton { id: shortRadio; text: "No proxy"; checked: true } }
            RoFormEntry {
                contentItem: RowLayout {
                    RoRadioButton { id: rowRadio; text: "Detect proxy configuration automatically" }
                    QQC2.Button { text: "?" }
                }
            }
            RoFormEntry { contentItem: RoRadioButton { id: longRadio; text: "Use proxy auto-configuration URL" } }
            RoFormEntry {
                id: noteEntry
                subtitle: "Medium security: a long explanation that belongs under the radio button it explains and wraps when needed"
                contentItem: RoRadioButton { id: noteRadio; text: "As above, plus Control, Alt and every other key combination" }
            }
            RoFormEntry { id: checkEntry; contentItem: QQC2.CheckBox { id: check; text: "Show values" } }
        }
    }

    FT.Form {
        id: titledForm
        y: 350
        width: parent.width
        RoFormGroup {
            RoFormEntry {
                id: titledEntry
                title: "Mode:"
                contentItem: RoRadioButton { id: titledRadio; text: "A control much longer than the title of its own entry, longer than half of the card it is shown in" }
            }
        }
    }

    TestCase {
        name: "FormEntry"
        when: windowShown

        function test_untitledTextIsShown() {
            for (const radio of [shortRadio, rowRadio, longRadio]) {
                tryVerify(() => radio.width >= radio.implicitWidth, 1000, radio.text + ": " + radio.width + " < " + radio.implicitWidth);
                verify(!radio.contentItem.truncated, radio.text);
            }
        }

        function test_cardHasReadableWidth() {
            verify(group.width >= Kirigami.Units.gridUnit * 30, "card width " + group.width);
        }

        function test_untitledStartsAtTheLeft() {
            compare(longRadio.mapToItem(group, 0, 0).x, shortRadio.mapToItem(group, 0, 0).x);
            verify(longRadio.mapToItem(group, 0, 0).x < group.width / 4);
        }

        function textCount(item, text) {
            let n = item.visible && item.text === text && !(item instanceof QQC2.CheckBox) ? 1 : 0;
            for (const child of item.children) {
                n += textCount(child, text);
            }
            return n;
        }

        function test_checkBoxTextOnce() {
            compare(textCount(checkEntry, check.contentItem.text), 1);
        }

        function test_subtitleGoesUnderUntitledControl() {
            tryVerify(() => noteRadio.width >= noteRadio.implicitWidth);
            compare(noteRadio.mapToItem(group, 0, 0).x, shortRadio.mapToItem(group, 0, 0).x);
            const label = findText(noteEntry, noteEntry.subtitle);
            verify(label.mapToItem(noteEntry, 0, 0).y >= noteRadio.mapToItem(noteEntry, 0, noteRadio.height).y);
            verify(label.mapToItem(noteEntry, 0, label.height).y <= noteEntry.height + 1);
        }

        function findText(item, text) {
            if (item.text === text) {
                return item;
            }
            for (const child of item.children) {
                const found = findText(child, text);
                if (found) {
                    return found;
                }
            }
            return null;
        }

        function test_longTitledControl() {
            tryVerify(() => titledRadio.width >= titledRadio.implicitWidth);
            verify(!titledRadio.contentItem.truncated);
        }

        function test_narrowWindowStaysInside() {
            scene.width = 300;
            tryVerify(() => group.width <= 300);
            tryVerify(() => titledRadio.mapToItem(titledEntry, titledRadio.width, 0).x <= titledEntry.width + 1);
            tryVerify(() => longRadio.mapToItem(group, longRadio.width, 0).x <= group.width + 1);
            scene.width = 1200;
            tryVerify(() => longRadio.width >= longRadio.implicitWidth);
        }

        // The underline is the keyboard focus mark, not a decoration.
        function test_focusLineOnlyWithFocus() {
            const line = longRadio.contentItem.children[0];
            verify(!line.visible);
            longRadio.forceActiveFocus(Qt.TabFocusReason);
            tryVerify(() => line.visible);
        }
    }
}
