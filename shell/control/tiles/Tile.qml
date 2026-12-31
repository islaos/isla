// One Control center tile: 88 high, the glyph over its title and state; the main area toggles, the chevron area opens its page.
import QtQuick
import qs.control.parts
import qs.control.tiles.face
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Tiles": radius 22, `raised`; main area padding 16 0 16 16,
// glyph 20 at the top, title 13 bold and state 12 dim 4 apart at the
// bottom; the 28 px chevron area with `chevronRight` 16 in ink faint on
// the glyph's row. On: the accent with its ink, state and chevron at 72%.
// Hover is colour only: on, the main area mixes the accent 14% toward the
// ink (two opaque ends); off, `fillHover` fades in over `raised` by
// opacity (`raised` and `hover` derive alike in dark). The chevron area
// gets the fill (on: the accent's ink at 10%); pressed, fill press over
// it. Two keyboard stops: `focusedArea` "main" or "more".
Item {
    id: tile

    required property TileDef def
    property string focusedArea: ""
    // The ControlView, for the chevron's detail().
    property var view: null

    readonly property color ink: def.on ? Theme.inkOnAccent : Theme.ink
    readonly property color quiet: def.on ? Qt.alpha(Theme.inkOnAccent, 0.72) : Theme.inkDim

    implicitHeight: 88

    // The right-click menu (mock "Tile menu"): flip the tile, open its
    // page, or open its section in the Settings app.
    function popupMenu(item, x, y) {
        const at = item.mapToItem(tile.view, x, y);
        tile.view.menu.popup(at.x, at.y, [
            {
                text: def.toggleLabel,
                glyph: def.glyph,
                action: () => def.toggle()
            },
            {
                text: qsTrId("control.tile.open").arg(def.title),
                glyph: Theme.glyph.chevronRight,
                action: () => def.detail(tile.view)
            },
            {
                text: qsTrId("control.tile.openInSettings"),
                glyph: Theme.glyph.settings,
                enabled: def.settingsSection !== "",
                action: () => tile.view.openSettings(def.settingsSection)
            }
        ]);
    }

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: tile.def.on ? (main.hot ? Theme.mix(Theme.accent, Theme.ink, 0.14) : Theme.accent) : Theme.raised

        Behavior on color {
            enabled: !Theme.reducedMotion

            ColorAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
    }

    HoverFill {
        radius: 22
        color: Theme.fillHover
        on: !tile.def.on && main.hot && !main.pressed
    }

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.fillPress
        visible: main.pressed
    }

    TileMore {
        id: more

        anchors.right: parent.right
        height: parent.height
        def: tile.def
        ink: tile.ink
        quiet: tile.quiet
        focused: tile.focusedArea === "more"
        onMenuRequested: (item, x, y) => tile.popupMenu(item, x, y)
        onOpened: tile.def.detail(tile.view)
    }

    Item {
        id: face

        width: more.x
        height: parent.height

        TileLabel {
            anchors.fill: parent
            def: tile.def
            ink: tile.ink
            quiet: tile.quiet
            textWidth: tile.width - 16 - 12
        }

        Ring {
            shown: tile.focusedArea === "main"
            cornerRadius: 22
        }

        MotionArea {
            id: main

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => mouse.button === Qt.RightButton ? tile.popupMenu(main, mouse.x, mouse.y) : tile.def.toggle()

            Accessible.role: Accessible.CheckBox
            Accessible.name: tile.def.title + ", " + tile.def.state
            Accessible.checkable: true
            Accessible.checked: tile.def.on
            Accessible.onPressAction: tile.def.toggle()
        }
    }
}
