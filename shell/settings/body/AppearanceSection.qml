pragma ComponentBehavior: Bound

// The settings card's Appearance group: Automatic, Light or Dark, the theme of each mode with its swatch, and the themes folder.
import QtQuick
import qs.services.state
import qs.services.theme
import qs.settings
import qs.ui

// Each choice applies at once to every island (IslaState.setIslandPref);
// Theme crossfades to it. The theme lists come from ThemeRegistry.options,
// so a theme file added to the folder shows up here live (docs/themes.md).
SettingsCard {
    id: section

    SettingRow {
        title: "Appearance"
        sub: "Automatic follows the system (Super+Shift+T)"

        Segmented {
            label: "Appearance"
            options: [["auto", "Automatic"], ["light", "Light"], ["dark", "Dark"]]
            current: IslaState.appearance
            onPicked: value => IslaState.setIslandPref("appearance", value)
        }
    }
    SettingRow {
        stacked: true
        title: "Light theme"

        ThemeChoices {
            width: parent.width
            variant: "light"
            current: IslaState.lightTheme
            onPicked: id => IslaState.setIslandPref("lightTheme", id)
        }
    }
    SettingRow {
        stacked: true
        title: "Dark theme"

        ThemeChoices {
            width: parent.width
            variant: "dark"
            current: IslaState.darkTheme
            onPicked: id => IslaState.setIslandPref("darkTheme", id)
        }
    }
    SettingRow {
        title: "Open themes folder"
        sub: "Your own themes: JSON files, see docs/themes.md"

        Rectangle {
            id: open

            width: openRow.implicitWidth + 24
            height: 30
            radius: 15
            color: openMouse.containsMouse ? Theme.fillPress : Theme.fillHover
            activeFocusOnTab: true

            Accessible.role: Accessible.Button
            Accessible.name: "Open themes folder"
            Accessible.onPressAction: ThemeRegistry.openFolder()
            Keys.onSpacePressed: ThemeRegistry.openFolder()
            Keys.onReturnPressed: ThemeRegistry.openFolder()
            Keys.onEnterPressed: ThemeRegistry.openFolder()

            FocusRing {
                visible: open.activeFocus
                radius: 18
            }

            Row {
                id: openRow

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 13
                    // nf-md-folder_open
                    text: String.fromCodePoint(0xF0770)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Open"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
            }

            MouseArea {
                id: openMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ThemeRegistry.openFolder()
            }
        }
    }

    // The keyboard focus ring every settings control draws, 3 px out.
    component FocusRing: Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        color: "transparent"
        border.width: 2
        border.color: Theme.ink
    }

    // The themes of one variant as chips, the current one marked.
    component ThemeChoices: Flow {
        id: choices

        property string variant
        property string current

        signal picked(string id)

        spacing: 6

        Repeater {
            model: ThemeRegistry.options(choices.variant)

            delegate: ThemeChoice {
                on: modelData.id === choices.current
                onClicked: choices.picked(modelData.id)
            }
        }
    }

    // One theme: its swatch and name on a 30 px pill; chosen, the accent
    // tint with an accent ring and ink text.
    component ThemeChoice: Rectangle {
        id: choice

        required property var modelData
        property bool on: false

        signal clicked

        implicitWidth: choiceRow.implicitWidth + 18
        implicitHeight: 30
        radius: 15
        color: on ? Theme.accentTint : mouse.containsMouse ? Theme.fillHover : Theme.fill
        border.width: on ? 1.5 : 0
        border.color: Theme.accent
        activeFocusOnTab: true

        Accessible.role: Accessible.RadioButton
        Accessible.name: modelData.name
        Accessible.checkable: true
        Accessible.checked: on
        Accessible.onPressAction: clicked()
        Keys.onSpacePressed: clicked()
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()

        FocusRing {
            visible: choice.activeFocus
            radius: 18
        }

        Row {
            id: choiceRow

            x: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7

            ThemeSwatch {
                anchors.verticalCenter: parent.verticalCenter
                colors: choice.modelData.swatch
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: choice.modelData.name
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: choice.on ? Theme.ink : Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: choice.clicked()
        }
    }

    // A theme in miniature, 28 x 18: its sheet, a raised block with an
    // ink bar, an accent dot. `colors` is [sheet, raised, ink, accent].
    component ThemeSwatch: Rectangle {
        id: swatch

        property var colors: []

        width: 28
        height: 18
        radius: 6
        color: colors[0]
        border.width: 1
        border.color: Theme.line

        Rectangle {
            x: 3
            y: 3
            width: 15
            height: 12
            radius: 3
            color: swatch.colors[1]

            Rectangle {
                x: 3
                y: 3
                width: 9
                height: 2
                radius: 1
                color: swatch.colors[2]
            }
            Rectangle {
                x: 3
                y: 7
                width: 6
                height: 2
                radius: 1
                color: swatch.colors[2]
            }
        }
        Rectangle {
            x: 20
            y: 6
            width: 6
            height: 6
            radius: 3
            color: swatch.colors[3]
        }
    }
}
