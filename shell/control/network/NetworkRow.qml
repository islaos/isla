pragma ComponentBehavior: Bound

// A Wi-Fi network's row in Known or Other networks: signal and lock glyph, name, saved or security line; open, its password form, the loading bar or an error.
import QtQuick
import Quickshell.Networking
import qs.control.parts
import qs.control.states
import qs.services.network
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Open row": the row's area gets `fill` (faded by opacity) and
// the inline part starts at 48 with 12 under it, its height on the list
// spring (0.3 / 0.82; it snaps under reduced motion). The line reads
// "Saved, WPA2", "WPA3" or "Open network", and "Connecting" in the accent
// while it joins.
Item {
    id: row

    required property var net
    required property var wifi
    // The hub keys' focused stop in this row: "row", a form key, or "".
    property string focusKey

    signal leave(int dir)

    readonly property bool open: wifi.openName === net.name
    readonly property bool busy: wifi.busyName === net.name
    // Joining, whoever started it (NetworkManager's autoconnect too).
    readonly property bool joining: busy || net.state === ConnectionState.Connecting
    readonly property bool form: open && !busy && wifi.formOpen
    // Saved before this row opened: a failed first attempt saves a profile,
    // which says nothing until it connects.
    readonly property bool saved: net.known && (!open || wifi.wasKnown)

    width: parent ? parent.width : 0
    implicitHeight: head.implicitHeight + drop.value

    HoverFill {
        radius: 14
        color: Theme.fill
        on: row.open
    }

    ListRow {
        id: head

        glyph: Networks.signalGlyph(row.net)
        title: row.net.name
        sub: row.joining ? qsTrId("control.networkRow.connecting") : row.saved ? (Networks.isOpen(row.net) ? qsTrId("control.networkRow.savedOpenNetwork") : qsTrId("control.networkRow.saved").arg(Networks.security(row.net))) : Networks.isOpen(row.net) ? qsTrId("control.networkRow.openNetwork") : Networks.security(row.net)
        subColor: row.joining ? Theme.accent : Theme.inkDim
        hoverable: !row.open
        focused: row.focusKey === "row"
        onClicked: row.wifi.press(row.net)
    }

    Item {
        y: head.height
        width: parent.width
        height: drop.value
        clip: true
        visible: height > 0.5

        Spring {
            id: drop

            target: row.open ? inline.implicitHeight + 12 : 0
            response: 0.3
            dampingFraction: 0.82
            epsilon: 0.5
            window: row.Window.window
        }

        Item {
            id: inline

            x: 48
            width: parent.width - 48 - 12
            implicitHeight: row.busy ? bar.height + 4 : loader.item ? (loader.item as Item).implicitHeight : message.implicitHeight

            LoadingBar {
                id: bar

                y: 4
                width: parent.width
                visible: row.busy
            }

            ErrorLine {
                id: message

                visible: row.open && !row.busy && !row.form && text !== ""
                text: row.wifi.error
            }

            Loader {
                id: loader

                width: parent.width
                active: row.form

                sourceComponent: PasswordForm {
                    wifi: row.wifi
                    net: row.net
                    focusKey: ["field", "eye", "cancel", "connect"].includes(row.focusKey) ? row.focusKey : ""
                    onLeave: dir => row.leave(dir)
                }
            }
        }
    }
}
