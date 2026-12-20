pragma ComponentBehavior: Bound

// The address suggestions listed under a recipients line, the keyboard's pick lit.
import QtQuick

// `owner` is the RecipientField whose `matches` it lists and whose `add` a
// click calls.
Column {
    id: list

    required property var owner

    Repeater {
        model: list.owner.matches

        RecipientHit {
            id: hit

            width: list.width
            picked: hit.index === list.owner.pick
            onChosen: list.owner.add(hit.modelData)
        }
    }
}
