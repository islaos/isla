pragma ComponentBehavior: Bound

// One sound card in the Settings app's Sound: its name and the profile in use; open, the pick list of its profiles with the check on the current one.
import QtQuick
import qs.control.parts
import qs.services.audio
import qs.services.state
import qs.ui

// The Output group's pick list (DeviceGroup): the row opens a `fill`
// list (padding 4, radius 14) that drops on the list spring (0.3 / 0.82).
// `focusIndex` 0 is the row, 1 on its profiles while open.
Column {
    id: row

    required property var card
    // The group keeps which card is open, by id: a profile change gives
    // every card a new object.
    property bool open: false
    property int focusIndex: -1

    signal toggled

    readonly property int stops: 1 + (open ? card.profiles.length : 0)

    function activate(i) {
        if (i === 0)
            toggled();
        else
            Cards.setProfile(card, card.profiles[i - 1].index);
    }

    width: parent ? parent.width : 0

    ListRow {
        glyph: Theme.glyph.speaker
        title: row.card.description
        sub: Cards.profileName(row.card)
        trail: row.open ? Theme.glyph.chevronDown : Theme.glyph.chevronRight
        focused: row.focusIndex === 0
        onClicked: row.toggled()
    }

    Item {
        width: parent.width
        height: drop.value
        clip: true
        visible: height > 0.5

        Spring {
            id: drop

            target: row.open ? pick.height + 8 : 0
            response: 0.3
            dampingFraction: 0.82
            epsilon: 0.5
            window: row.Window.window
        }

        Rectangle {
            id: pick

            width: parent.width
            height: column.implicitHeight + 8
            radius: 14
            color: Theme.fill

            Accessible.role: Accessible.List
            Accessible.name: qsTrId("control.cardRow.profiles").arg(row.card.description)

            Column {
                id: column

                x: 4
                y: 4
                width: parent.width - 8

                Repeater {
                    model: row.card.profiles

                    delegate: ListRow {
                        required property var modelData
                        required property int index

                        compact: true
                        title: modelData.description
                        selected: modelData.index === row.card.current
                        trail: selected ? Theme.glyph.check : ""
                        trailColor: Theme.accent
                        focused: row.focusIndex === index + 1
                        onClicked: Cards.setProfile(row.card, modelData.index)
                    }
                }
            }
        }
    }
}
