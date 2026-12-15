pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kwindowsystem
import org.kde.systemsettings
import org.kde.systemsettings.nav 1.0
import "." as RoSidebar

Kirigami.ScrollablePage {
    id: subSubCategoryColumn

    Kirigami.Theme.colorSet: Kirigami.Theme.View
    Kirigami.Theme.inherit: false

    SystemPalette {
        id: sidebarPalette
        colorGroup: SystemPalette.Active
    }

    background: Rectangle {
        color: sidebarPalette.window
    }

    readonly property var elements: [
        {
            icon: "zoom-in",
            title: i18nc("@title Category name in sidebar", "Zoom & Magnifier")
        },
        {
            icon: "notifications",
            title: i18nc("@title Category name in sidebar", "System Bell")
        },
        {
            icon: "input-keyboard",
            title: i18nc("@title Category name in sidebar", "Modifier Keys")
        },
        {
            icon: "view-filter",
            title: i18nc("@title Category name in sidebar", "Keyboard Filters")
        },
        {
            icon: "input-mouse",
            title: i18nc("@title Category name in sidebar", "Mouse Navigation")
        },
        {
            icon: "input-mouse-click-left",
            title: i18nc("@title Category name in sidebar", "Dwell Clicker")
        },
        {
            icon: "text-speak",
            title: i18nc("@title Category name in sidebar", "Screen Reader")
        },
        {
            icon: "view-visible",
            title: i18nc("@title Category name in sidebar", "Color Blindness Correction")
        },
        {
            icon: "image-invert-symbolic",
            title: i18nc("@title Category name in sidebar, for inverting screen colors", "Invert")
        },
        {
            icon: "cursor-arrow",
            title: i18nc("@title Category name in sidebar, shake pointer to find it", "Shake Pointer"),
            // Same as kcm_access/main.qml: Shake Pointer is Wayland only.
            available: KWindowSystem.isPlatformWayland
        }
    ]

    header: Kirigami.AbstractApplicationHeader {
        id: pageHeader

        background: Rectangle {
            color: sidebarPalette.window
        }

        contentItem: RowLayout {
            id: rowLayout
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing

            NavButton {
                id: backNavBtn
                symbol: "<"
                enabled: true
                tooltip: i18nc("@action:button go back", "Back")
                onClicked: {
                    SettingsNav.goBack();
                }
            }

            NavButton {
                id: forwardNavBtn
                symbol: ">"
                enabled: false
                tooltip: i18nc("keyboard label", "Forward")
            }

            QQC2.Label {
                id: headerTitle
                color: sidebarPalette.windowText
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: SettingsNav.level2Title !== "" ? SettingsNav.level2Title : i18nc("Category", "Accessibility")
                font.bold: true
                font.pixelSize: 14
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            RoSidebar.HamburgerMenuButton {
                id: hamburgerMenuButton
                palette.buttonText: sidebarPalette.buttonText
            }
        }
    }

    ListView {
        id: subSubView

        anchors.fill: parent
        model: subSubCategoryColumn.elements
        currentIndex: SettingsNav.accessIndex
        activeFocusOnTab: true
        keyNavigationWraps: true
        Accessible.role: Accessible.List

        delegate: QQC2.ItemDelegate {
            id: delegate

            required property int index
            required property var modelData

            // Keep the list identical to kcm_access/main.qml: the index maps to its
            // StackLayout page, so unavailable entries are hidden, not removed.
            visible: modelData.available === undefined || modelData.available
            width: ListView.view?.width ?? 0
            height: visible ? implicitHeight : 0
            text: modelData.title
            icon.name: modelData.icon

            highlighted: ListView.isCurrentItem

            contentItem: RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Kirigami.IconTitleSubtitle {
                    Layout.fillWidth: true
                    icon: icon.fromControlsIcon(delegate.icon)
                    title: delegate.text
                    selected: delegate.highlighted || delegate.pressed
                    color: selected ? sidebarPalette.highlightedText : sidebarPalette.text
                }
            }

            onClicked: {
                SettingsNav.selectAccessPage(index);
                subSubView.currentIndex = index;
            }

            Keys.onEnterPressed: clicked()
            Keys.onReturnPressed: clicked()
            Keys.onEscapePressed: SettingsNav.goBack()

            Keys.onLeftPressed: {
                if (!LayoutMirroring.enabled) {
                    SettingsNav.goBack();
                }
            }
            Keys.onRightPressed: {
                if (LayoutMirroring.enabled) {
                    SettingsNav.goBack();
                }
            }
        }
    }
}
