pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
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

    // Children of the subcategory opened from SubCategoryPage (stock
    // systemsettings shows them the same way). Not used for Accessibility.
    DelegateModel {
        id: childModules
        model: SettingsNav.level2IsAccess ? null : systemsettings.subCategoryModel
        rootIndex: SettingsNav.level2Index ?? null
        delegate: RoSidebar.CategoryItem {
            id: moduleDelegate

            required property int index
            required property var model
            required property string iconName

            foregroundColor: sidebarPalette.text
            selectionForegroundColor: sidebarPalette.highlightedText
            width: subSubView.width
            text: model.display
            icon.name: iconName
            highlighted: subSubView.currentIndex === index

            onClicked: {
                subSubCategoryColumn.moduleRow = index;
                pendingLoad.restart();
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

    // Ro: let the new selection show before the page load (see CategoriesPage).
    Timer {
        id: pendingLoad
        interval: 32
        onTriggered: systemsettings.loadModule(childModules.modelIndex(subSubCategoryColumn.moduleRow))
    }

    // Opening a subcategory loads its first module (or its own page).
    property int moduleRow: 0
    Connections {
        target: SettingsNav
        function onLevel2IndexChanged() {
            pendingLoad.stop();
            subSubCategoryColumn.moduleRow = 0;
        }
    }

    // Accessibility: the same list as kcm_access/main.qml. A ListView with its
    // own delegate ignores an external DelegateModel, so both lists are
    // DelegateModels and the ListView only switches between them.
    DelegateModel {
        id: accessPages
        model: subSubCategoryColumn.elements
        delegate: QQC2.ItemDelegate {
            id: delegate

            required property int index
            required property var modelData

            // Keep the list identical to kcm_access/main.qml: the index maps to its
            // StackLayout page, so unavailable entries are hidden, not removed.
            visible: modelData.available === undefined || modelData.available
            width: subSubView.width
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
        model: SettingsNav.level2IsAccess ? accessPages : childModules
        currentIndex: SettingsNav.level2IsAccess ? SettingsNav.accessIndex : subSubCategoryColumn.moduleRow
        activeFocusOnTab: true
        keyNavigationWraps: true
        Accessible.role: Accessible.List
    }
}
