// The switcher's card (HANDOFF "Overlay dialog", switcher): 1040 wide on the sheet, a hairline ring and a deep shadow, the head over the strip of windows.
import QtQuick
import QtQuick.Effects
import qs.services.state
import qs.switcher.strip
import "switcher.js" as Order

Rectangle {
    id: card

    // This card's monitor is the switcher's: only then does it list the
    // windows, so the other monitors' cards build nothing.
    property bool here: false
    // The previews capture (one frame each) while this is on.
    property bool capturing: false

    width: 1040
    height: column.implicitHeight + 40
    radius: 34
    color: Theme.sheet
    border.width: 1
    border.color: Theme.line

    RectangularShadow {
        anchors.fill: parent
        z: -1
        radius: card.radius
        blur: 80
        offset.y: 24
        color: Theme.shadow
    }

    Column {
        id: column

        x: 20
        y: 20
        width: card.width - 40
        spacing: 16

        SwitcherHead {
            width: parent.width
            window: card.here ? Switcher.current : null
            workspace: card.here ? Order.workspaceOf(Switcher.groups, Switcher.selected) : null
        }

        Strip {
            id: strip

            width: parent.width
            groups: card.here ? Switcher.groups : []
            selected: Switcher.selected
            capturing: card.capturing
            onPicked: toplevel => Switcher.pick(toplevel)
        }
    }

    Connections {
        target: Switcher

        function onArmedChanged() {
            if (Switcher.armed && card.here)
                strip.reset();
        }
    }
}
