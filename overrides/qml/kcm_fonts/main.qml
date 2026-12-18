/*
    SPDX-FileCopyrightText: 2015 Antonis Tsiapaliokas <antonis.tsiapaliokas@kde.org>
    SPDX-FileCopyrightText: 2017 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2019 Benjamin Port <benjamin.port@enioka.com>
    SPDX-FileCopyrightText: 2026 Ro-KDE Team
    SPDX-License-Identifier: LGPL-2.0-only
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QtControls
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.config // KAuthorized

import org.kde.plasma.kcm.fonts as FontsKCM

KCM.SimpleKCM {
    id: root
    title: i18nc("Category", "Fonts")
    globalToolBarStyle: Kirigami.ApplicationHeaderStyle.None

    background: Rectangle {
        color: pagePalette.window
    }

    readonly property bool usingHugeFont: generalFontWidget.font.pointSize > 14
        || fixedWidthFontWidget.font.pointSize > 14
        || smallFontWidget.font.pointSize > 14
        || toolbarFontWidget.font.pointSize > 14
        || menuFontWidget.font.pointSize > 14

    readonly property bool usingInadvisablySmallFont: generalFontWidget.font.pointSize < 7
        || fixedWidthFontWidget.font.pointSize < 7
        || toolbarFontWidget.font.pointSize < 7
        || menuFontWidget.font.pointSize < 7

    readonly property bool usingDisplayFont: [
        generalFontWidget.font.family,
        fixedWidthFontWidget.font.family,
        smallFontWidget.font.family,
        toolbarFontWidget.font.family,
        menuFontWidget.font.family
    ].some(a => a && (a.includes("Display") || a.includes(i18nc("Sub-string in a font name; 'Display' as in display font", "Display"))))

    Kirigami.Action {
        id: kscreenAction
        visible: KAuthorized.authorizeControlModule("kcm_kscreen")
        text: i18n("Adjust Global Scale…")
        icon.name: "preferences-desktop-display"
        onTriggered: KCM.KCMLauncher.open("kcm_kscreen")
    }

    headerPaddingEnabled: false
    header: ColumnLayout {
        spacing: 0

        Kirigami.InlineMessage {
            id: hugeFontsMessage
            Layout.fillWidth: true
            position: Kirigami.InlineMessage.Position.Header
            type: Kirigami.MessageType.Warning
            showCloseButton: true
            text: i18n("Very large fonts may produce odd-looking results. Instead of using a very large font size, consider adjusting the global screen scale.")

            Connections {
                target: kcm
                function onFontsHaveChanged() {
                    hugeFontsMessage.visible = root.usingHugeFont;
                }
            }

            actions: [ kscreenAction ]
        }

        Kirigami.InlineMessage {
            id: displayFontsMessage
            Layout.fillWidth: true
            position: Kirigami.InlineMessage.Position.Header
            type: Kirigami.MessageType.Warning
            showCloseButton: true
            text: xi18nc("@info", "“Display” fonts are <link url='https://wikipedia.org/wiki/Display_typeface'>not intended for use on computer displays</link>, and may produce odd results. Consider using a different font.")

            onLinkActivated: (url) => Qt.openUrlExternally(url)

            Connections {
                target: kcm
                function onFontsHaveChanged() {
                    displayFontsMessage.visible = root.usingDisplayFont;
                }
            }
        }

        Kirigami.InlineMessage {
            id: fontTooSmallMessage
            Layout.fillWidth: true
            position: Kirigami.InlineMessage.Position.Header
            type: Kirigami.MessageType.Warning
            showCloseButton: true
            text: i18nc("@info:usagetip", "Plasma is not designed to be usable with fonts smaller than 4pt. Size has been reset to 4pt.")

            Connections {
                target: kcm
                function onFontTooSmall() {
                    fontTooSmallMessage.visible = true
                }
            }
        }

        Kirigami.InlineMessage {
            id: fontInadvisablySmall
            Layout.fillWidth: true
            position: Kirigami.InlineMessage.Position.Header
            type: Kirigami.MessageType.Warning
            showCloseButton: true
            text: i18nc("@info:usagetip", "Very small fonts may produce odd-looking results. Instead of using a very small font size, consider adjusting the global screen scale.")

            actions: [ kscreenAction ]

            Connections {
                target: kcm
                function onFontsHaveChanged() {
                    fontInadvisablySmall.visible = !fontTooSmallMessage.visible && root.usingInadvisablySmallFont;
                }
            }
        }
    }

    SystemPalette {
        id: pagePalette
        colorGroup: SystemPalette.Active
    }

    component FontChoice: QtControls.ComboBox {
        id: choice

        Layout.preferredWidth: 220
        implicitHeight: Math.max(implicitContentHeight + 2 * Kirigami.Units.smallSpacing,
                                 Kirigami.Units.gridUnit * 2)
        leftPadding: Kirigami.Units.largeSpacing
        rightPadding: leftPadding + indicator.width + spacing

        contentItem: QtControls.Label {
            text: choice.displayText
            color: choice.enabled ? choice.palette.buttonText : choice.palette.mid
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        indicator: Kirigami.Icon {
            x: choice.mirrored ? choice.leftPadding : choice.width - width - choice.leftPadding
            y: (choice.height - height) / 2
            width: Kirigami.Units.iconSizes.small
            height: width
            source: "go-down-symbolic"
            color: choice.palette.buttonText
        }

        background: Rectangle {
            radius: Kirigami.Units.smallSpacing * 2
            color: choice.down || choice.hovered ? choice.palette.base : choice.palette.button
            border.width: choice.visualFocus ? 2 : 1
            border.color: choice.visualFocus ? choice.palette.highlight : choice.palette.mid
        }
    }

    FontsKCM.DevicePixelRatioHelper {
        id: dprHelper
        window: root.Window.window
    }

    QtControls.ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth

        background: Rectangle {
            color: pagePalette.window
        }

        ColumnLayout {
            id: mainCardsLayout
            width: Math.min(Math.max(0, parent ? parent.width - Kirigami.Units.gridUnit * 2 : 0), 720)
            anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
            spacing: Kirigami.Units.largeSpacing * 1.5

            GridLayout {
                Layout.fillWidth: true
                columns: heading.implicitWidth + adjustAllButton.implicitWidth + columnSpacing <= width ? 2 : 1
                columnSpacing: Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.smallSpacing

                Kirigami.Heading {
                    id: heading
                    Layout.fillWidth: true
                    level: 2
                    text: root.title
                    wrapMode: Text.WordWrap
                    color: pagePalette.windowText
                    font.weight: Font.DemiBold
                }

                QtControls.Button {
                    id: adjustAllButton
                    objectName: "roAdjustAllFonts"
                    Layout.alignment: Qt.AlignRight
                    text: i18n("Adjust All…")
                    icon.name: "font-select-symbolic"
                    highlighted: true
                    padding: Kirigami.Units.smallSpacing * 2
                    leftPadding: Kirigami.Units.largeSpacing
                    rightPadding: leftPadding
                    palette.buttonText: pagePalette.highlightedText

                    background: Rectangle {
                        radius: Kirigami.Units.smallSpacing * 2
                        color: adjustAllButton.down ? pagePalette.mid
                             : adjustAllButton.hovered
                               ? Qt.tint(pagePalette.highlight, Qt.rgba(pagePalette.highlightedText.r,
                                                                        pagePalette.highlightedText.g,
                                                                        pagePalette.highlightedText.b, 0.08))
                               : pagePalette.highlight
                        border.width: adjustAllButton.visualFocus ? 2 : 0
                        border.color: pagePalette.highlightedText
                    }

                    Keys.onReturnPressed: clicked()
                    Keys.onEnterPressed: clicked()
                    onClicked: kcm.adjustAllFonts()

                    enabled: !kcm.fontsSettings.isImmutable("font")
                          || !kcm.fontsSettings.isImmutable("fixed")
                          || !kcm.fontsSettings.isImmutable("smallestReadableFont")
                          || !kcm.fontsSettings.isImmutable("toolBarFont")
                          || !kcm.fontsSettings.isImmutable("menuFont")
                          || !kcm.fontsSettings.isImmutable("activeFont")
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Rectangle {
                    Layout.fillWidth: true
                    radius: 12
                    color: pagePalette.base
                    implicitHeight: cardCol1.implicitHeight + Kirigami.Units.largeSpacing * 2

                    ColumnLayout {
                        id: cardCol1
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: Kirigami.Units.largeSpacing
                        }
                        spacing: 0

                        Kirigami.Heading {
                            Layout.fillWidth: true
                            Layout.bottomMargin: Kirigami.Units.smallSpacing
                            level: 4
                            text: i18n("System Fonts")
                            wrapMode: Text.WordWrap
                            color: pagePalette.text
                            font.weight: Font.DemiBold
                        }

                        FontWidget {
                            foregroundColor: pagePalette.text
                            id: generalFontWidget
                            label: i18n("General font")
                            tooltipText: i18n("Select general font")
                            category: "font"
                            font: kcm.fontsSettings.font

                            KCM.SettingStateBinding {
                                configObject: kcm.fontsSettings
                                settingName: "font"
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: pagePalette.text
                            opacity: 0.06
                        }

                        FontWidget {
                            foregroundColor: pagePalette.text
                            id: fixedWidthFontWidget
                            label: i18n("Fixed width font")
                            tooltipText: i18n("Select fixed width font")
                            category: "fixed"
                            font: kcm.fontsSettings.fixed

                            KCM.SettingStateBinding {
                                configObject: kcm.fontsSettings
                                settingName: "fixed"
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: pagePalette.text
                            opacity: 0.06
                        }

                        FontWidget {
                            foregroundColor: pagePalette.text
                            id: smallFontWidget
                            label: i18n("Small font")
                            tooltipText: i18n("Select small font")
                            category: "smallestReadableFont"
                            font: kcm.fontsSettings.smallestReadableFont

                            KCM.SettingStateBinding {
                                configObject: kcm.fontsSettings
                                settingName: "smallestReadableFont"
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: pagePalette.text
                            opacity: 0.06
                        }

                        FontWidget {
                            foregroundColor: pagePalette.text
                            id: toolbarFontWidget
                            label: i18n("Toolbar font")
                            tooltipText: i18n("Select toolbar font")
                            category: "toolBarFont"
                            font: kcm.fontsSettings.toolBarFont

                            KCM.SettingStateBinding {
                                configObject: kcm.fontsSettings
                                settingName: "toolBarFont"
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: pagePalette.text
                            opacity: 0.06
                        }

                        FontWidget {
                            foregroundColor: pagePalette.text
                            id: menuFontWidget
                            label: i18n("Menu font")
                            tooltipText: i18n("Select menu font")
                            category: "menuFont"
                            font: kcm.fontsSettings.menuFont

                            KCM.SettingStateBinding {
                                configObject: kcm.fontsSettings
                                settingName: "menuFont"
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: pagePalette.text
                            opacity: 0.06
                        }

                        FontWidget {
                            foregroundColor: pagePalette.text
                            label: i18n("Window title font")
                            tooltipText: i18n("Select window title font")
                            category: "activeFont"
                            font: kcm.fontsSettings.activeFont

                            KCM.SettingStateBinding {
                                configObject: kcm.fontsSettings
                                settingName: "activeFont"
                            }
                        }
                    }
                }
            }

            // ==========================================
            // KART 2: İşleme ve Kenar Yumuşatma
            // ==========================================
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Rectangle {
                    Layout.fillWidth: true
                    radius: 12
                    color: pagePalette.base
                    implicitHeight: cardCol2.implicitHeight + Kirigami.Units.largeSpacing * 2

                    ColumnLayout {
                        id: cardCol2
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: Kirigami.Units.largeSpacing
                        }
                        spacing: 0

                        Kirigami.Heading {
                            Layout.fillWidth: true
                            Layout.bottomMargin: Kirigami.Units.smallSpacing
                            level: 4
                            text: i18n("Rendering and Anti-Aliasing")
                            wrapMode: Text.WordWrap
                            color: pagePalette.text
                            font.weight: Font.DemiBold
                        }

                        // Anti-Aliasing
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: Math.max(rowImplicitHeight, Kirigami.Units.gridUnit * 2.5)
                            readonly property real rowImplicitHeight: smoothingRow.implicitHeight + Kirigami.Units.smallSpacing * 2

                            RowLayout {
                                id: smoothingRow
                                anchors {
                                    fill: parent
                                    leftMargin: Kirigami.Units.smallSpacing
                                    rightMargin: Kirigami.Units.smallSpacing
                                }
                                spacing: Kirigami.Units.largeSpacing

                                QtControls.Label {
                                    text: i18n("Anti-Aliasing")
                                    font.weight: Font.DemiBold
                                    color: pagePalette.text
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                }

                                QtControls.Switch {
                                    id: antiAliasingCheckBox
                                    Accessible.name: i18n("Anti-Aliasing:")
                                    indicator: Rectangle {
                                        implicitWidth: Kirigami.Units.gridUnit * 2
                                        implicitHeight: Kirigami.Units.gridUnit
                                        x: antiAliasingCheckBox.leftPadding
                                        y: (antiAliasingCheckBox.height - height) / 2
                                        radius: height / 2
                                        color: antiAliasingCheckBox.checked ? pagePalette.highlight : pagePalette.button
                                        border.width: antiAliasingCheckBox.visualFocus ? 2 : 1
                                        border.color: antiAliasingCheckBox.visualFocus ? pagePalette.highlightedText : pagePalette.mid
                                        opacity: antiAliasingCheckBox.enabled ? 1 : 0.5

                                        Rectangle {
                                            width: parent.height - Kirigami.Units.smallSpacing
                                            height: width
                                            y: (parent.height - height) / 2
                                            x: y + (parent.width - width - 2 * y) * antiAliasingCheckBox.visualPosition
                                            radius: width / 2
                                            color: antiAliasingCheckBox.checked ? pagePalette.highlightedText : pagePalette.buttonText
                                        }
                                    }
                                    checked: kcm.fontsAASettings.antiAliasing
                                    onToggled: kcm.fontsAASettings.antiAliasing = checked

                                    KCM.SettingStateBinding {
                                        configObject: kcm.fontsAASettings
                                        settingName: "antiAliasing"
                                        extraEnabledConditions: !kcm.fontsAASettings.isAaImmutable
                                    }
                                }

                                Kirigami.ContextualHelpButton {
                                    toolTipText: xi18nc("@info:tooltip Anti-Aliasing", "Pixels on displays are generally aligned in a grid. Therefore shapes of fonts that do not align with this grid will look blocky and wrong unless <emphasis>anti-aliasing</emphasis> techniques are used to reduce this effect. You generally want to keep this option enabled unless it causes problems.")
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: pagePalette.text
                            opacity: 0.06
                        }

                        // Exclude range from anti-aliasing
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: Math.max(rowImplicitHeight, Kirigami.Units.gridUnit * 2.5)
                            readonly property real rowImplicitHeight: excludeRow.implicitHeight + Kirigami.Units.smallSpacing * 2

                            RowLayout {
                                id: excludeRow
                                anchors {
                                    fill: parent
                                    leftMargin: Kirigami.Units.smallSpacing
                                    rightMargin: Kirigami.Units.smallSpacing
                                }
                                spacing: Kirigami.Units.largeSpacing

                                QtControls.Label {
                                    text: i18n("Exclude range from anti-aliasing")
                                    font.weight: Font.DemiBold
                                    color: pagePalette.text
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                }

                                QtControls.Switch {
                                    id: excludeCheckBox
                                    Accessible.name: i18n("Exclude range from anti-aliasing")
                                    indicator: Rectangle {
                                        implicitWidth: Kirigami.Units.gridUnit * 2
                                        implicitHeight: Kirigami.Units.gridUnit
                                        x: excludeCheckBox.leftPadding
                                        y: (excludeCheckBox.height - height) / 2
                                        radius: height / 2
                                        color: excludeCheckBox.checked ? pagePalette.highlight : pagePalette.button
                                        border.width: excludeCheckBox.visualFocus ? 2 : 1
                                        border.color: excludeCheckBox.visualFocus ? pagePalette.highlightedText : pagePalette.mid
                                        opacity: excludeCheckBox.enabled ? 1 : 0.5

                                        Rectangle {
                                            width: parent.height - Kirigami.Units.smallSpacing
                                            height: width
                                            y: (parent.height - height) / 2
                                            x: y + (parent.width - width - 2 * y) * excludeCheckBox.visualPosition
                                            radius: width / 2
                                            color: excludeCheckBox.checked ? pagePalette.highlightedText : pagePalette.buttonText
                                        }
                                    }
                                    checked: kcm.fontsAASettings.exclude
                                    onToggled: kcm.fontsAASettings.exclude = checked

                                    KCM.SettingStateBinding {
                                        configObject: kcm.fontsAASettings
                                        settingName: "exclude"
                                        extraEnabledConditions: !kcm.fontsAASettings.isAaImmutable && antiAliasingCheckBox.checked
                                    }
                                }
                            }
                        }

                        // Excluded range (from - to)
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: Math.max(rowImplicitHeight, Kirigami.Units.gridUnit * 2.5)
                            readonly property real rowImplicitHeight: excludeRangeRow.implicitHeight + Kirigami.Units.smallSpacing * 2
                            enabled: antiAliasingCheckBox.enabled && antiAliasingCheckBox.checked

                            RowLayout {
                                id: excludeRangeRow
                                anchors {
                                    fill: parent
                                    leftMargin: Kirigami.Units.smallSpacing
                                    rightMargin: Kirigami.Units.smallSpacing
                                }
                                spacing: Kirigami.Units.largeSpacing

                                Item { Layout.fillWidth: true }

                                QtControls.SpinBox {
                                    id: excludeFromSpinBox
                                    stepSize: 1
                                    onValueModified: kcm.fontsAASettings.excludeFrom = value
                                    textFromValue: function(value, locale) { return i18n("%1 pt", value)}
                                    valueFromText: function(text, locale) { return parseInt(text) }
                                    editable: true
                                    value: kcm.fontsAASettings.excludeFrom

                                    KCM.SettingStateBinding {
                                        configObject: kcm.fontsAASettings
                                        settingName: "excludeFrom"
                                        extraEnabledConditions: excludeCheckBox.checked
                                    }
                                }

                                QtControls.Label {
                                    horizontalAlignment: Text.AlignHCenter
                                    text: i18n("to")
                                    textFormat: Text.PlainText
                                    color: pagePalette.text
                                    enabled: excludeCheckBox.checked
                                }

                                QtControls.SpinBox {
                                    id: excludeToSpinBox
                                    stepSize: 1
                                    onValueModified: kcm.fontsAASettings.excludeTo = value
                                    textFromValue: function(value, locale) { return i18n("%1 pt", value)}
                                    valueFromText: function(text, locale) { return parseInt(text) }
                                    editable: true
                                    value: kcm.fontsAASettings.excludeTo

                                    KCM.SettingStateBinding {
                                        configObject: kcm.fontsAASettings
                                        settingName: "excludeTo"
                                        extraEnabledConditions: excludeCheckBox.checked
                                    }
                                }

                                Connections {
                                    target: kcm.fontsAASettings
                                    function onExcludeFromChanged() {
                                        excludeFromSpinBox.value = kcm.fontsAASettings.excludeFrom;
                                    }
                                    function onExcludeToChanged() {
                                        excludeToSpinBox.value = kcm.fontsAASettings.excludeTo;
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: pagePalette.text
                            opacity: 0.06
                        }

                        // Sub-pixel rendering
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: Math.max(rowImplicitHeight, Kirigami.Units.gridUnit * 2.5)
                            readonly property real rowImplicitHeight: subPixelRow.implicitHeight + Kirigami.Units.smallSpacing * 2

                            RowLayout {
                                id: subPixelRow
                                anchors {
                                    fill: parent
                                    leftMargin: Kirigami.Units.smallSpacing
                                    rightMargin: Kirigami.Units.smallSpacing
                                }
                                spacing: Kirigami.Units.largeSpacing

                                QtControls.Label {
                                    text: i18n("Sub-pixel Rendering")
                                    font.weight: Font.DemiBold
                                    color: pagePalette.text
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                }

                                FontChoice {
                                    id: subPixelCombo
                                    currentIndex: kcm.subPixelCurrentIndex
                                    onActivated: (index) => {
                                        kcm.subPixelCurrentIndex = index
                                    }
                                    model: kcm.subPixelOptionsModel
                                    textRole: "display"
                                    popup.width: popup.implicitWidth
                                    delegate: QtControls.ItemDelegate {
                                        id: subPixelDelegate
                                        contentItem: ColumnLayout {
                                            id: subPixelLayout
                                            Kirigami.Heading {
                                                id: subPixelComboText
                                                text: model.display
                                                textFormat: Text.PlainText
                                                level: 5
                                            }
                                            Image {
                                                id: subPixelComboImage
                                                Layout.preferredWidth: implicitWidth / dprHelper.devicePixelRatio
                                                Layout.preferredHeight: implicitHeight / dprHelper.devicePixelRatio
                                                source: kcm.imageProviderReady ? "image://preview/" + model.index + "_" + kcm.hintingCurrentIndex + "_" + dprHelper.devicePixelRatio : ""
                                                asynchronous: true
                                            }
                                        }
                                    }

                                    KCM.SettingStateBinding {
                                        configObject: kcm.fontsAASettings
                                        settingName: "subPixel"
                                        extraEnabledConditions: antiAliasingCheckBox.checked && !kcm.fontsAASettings.isAaImmutable
                                    }
                                }

                                Kirigami.ContextualHelpButton {
                                    toolTipText: xi18nc("@info:tooltip Sub-pixel rendering", "<para>On TFT or LCD screens every single pixel is actually composed of three or four smaller monochrome lights. These <emphasis>sub-pixels</emphasis> can be changed independently to further improve the quality of displayed fonts.</para> <para>The rendering quality is only improved if the selection matches the manner in which the sub-pixels of your display are aligned. Most displays have a linear ordering of <emphasis>RGB</emphasis> sub-pixels, some have <emphasis>BGR</emphasis> and some exotic orderings are not supported by this feature.</para>This does not work with CRT monitors.")
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: pagePalette.text
                            opacity: 0.06
                        }

                        // Hinting
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: Math.max(rowImplicitHeight, Kirigami.Units.gridUnit * 2.5)
                            readonly property real rowImplicitHeight: hintingRow.implicitHeight + Kirigami.Units.smallSpacing * 2

                            RowLayout {
                                id: hintingRow
                                anchors {
                                    fill: parent
                                    leftMargin: Kirigami.Units.smallSpacing
                                    rightMargin: Kirigami.Units.smallSpacing
                                }
                                spacing: Kirigami.Units.largeSpacing

                                QtControls.Label {
                                    text: i18n("Hinting")
                                    font.weight: Font.DemiBold
                                    color: pagePalette.text
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                }

                                FontChoice {
                                    id: hintingCombo
                                    currentIndex: kcm.hintingCurrentIndex
                                    onActivated: (index) => {
                                        kcm.hintingCurrentIndex = index
                                    }
                                    model: kcm.hintingOptionsModel
                                    textRole: "display"
                                    popup.width: popup.implicitWidth
                                    delegate: QtControls.ItemDelegate {
                                        id: hintingDelegate
                                        contentItem: ColumnLayout {
                                            id: hintingLayout
                                            Kirigami.Heading {
                                                id: hintingComboText
                                                text: model.display
                                                textFormat: Text.PlainText
                                                level: 5
                                            }
                                            Image {
                                                id: hintingComboImage
                                                Layout.preferredWidth: implicitWidth / dprHelper.devicePixelRatio
                                                Layout.preferredHeight: implicitHeight / dprHelper.devicePixelRatio
                                                source: kcm.imageProviderReady ? "image://preview/" + kcm.subPixelCurrentIndex + "_" + model.index + "_" + dprHelper.devicePixelRatio : ""
                                                asynchronous: true
                                            }
                                        }
                                    }

                                    KCM.SettingStateBinding {
                                        configObject: kcm.fontsAASettings
                                        settingName: "hinting"
                                        extraEnabledConditions: antiAliasingCheckBox.checked && !kcm.fontsAASettings.isAaImmutable
                                    }
                                }

                                Kirigami.ContextualHelpButton {
                                    toolTipText: xi18nc("@info:tooltip Hinting", "Hinting is a technique in which hints embedded in a font are used to enhance the rendering quality especially at small sizes. Stronger hinting generally leads to sharper edges but the small letters will less closely resemble their shape at big sizes.")
                                }
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: Kirigami.Units.largeSpacing
            }
        }
    }
}
