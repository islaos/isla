pragma ComponentBehavior: Bound

// The Power page's Session group: Lock, Suspend, Log out, Restart and Shut down; the last three ask through the countdown card first.
import QtQuick
import qs.control.parts
import qs.services.power
import qs.services.state

// HANDOFF "Slice 4", group "Session": five 80 px buttons, 8 apart, the
// glyph 4 above a 12 bold name, Lock's key under it, Shut down's glyph in
// `danger`. Lock and Suspend close the Control center and run at once
// (Suspend locks first); the others start the countdown on this monitor,
// over the Control center, which is still there after Cancel.
Group {
    id: group

    required property var view
    property int focusIndex: -1

    readonly property var actions: [
        {
            id: "lock",
            glyph: Theme.glyph.lock,
            //: Verb: lock the screen
            title: qsTr("Lock"),
            key: "Super+L" // i18n: not text
        },
        {
            id: "suspend",
            glyph: Theme.glyph.powerSleep,
            title: qsTr("Suspend")
        },
        {
            id: "logout",
            glyph: Theme.glyph.logout,
            title: qsTr("Log out")
        },
        {
            id: "reboot",
            glyph: Theme.glyph.restart,
            title: qsTr("Restart")
        },
        {
            id: "poweroff",
            glyph: Theme.glyph.power,
            title: qsTr("Shut down")
        }
    ]

    function activate(i) {
        const a = actions[i].id;
        if (a === "lock" || a === "suspend") {
            view.leave();
            if (a === "lock")
                Session.lock();
            else
                Session.suspend();
        } else {
            Session.ask(a, view.screenName);
        }
    }

    Caption {
        text: qsTr("Session")
    }

    Row {
        id: buttons

        width: parent.width
        spacing: 8

        Repeater {
            model: group.actions

            delegate: BigButton {
                required property var modelData
                required property int index

                width: (buttons.width - 32) / 5
                compact: true
                glyph: modelData.glyph
                glyphColor: modelData.id === "poweroff" ? Theme.danger : Theme.ink
                title: modelData.title
                key: modelData.key ?? ""
                focused: group.focusIndex === index
                onClicked: group.activate(index)
            }
        }
    }
}
