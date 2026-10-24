// The polkit dialog (HANDOFF "Slice 13"): 460 wide on the sheet, a hairline ring and a deep shadow; the head, Details, the user choice, the password field and the buttons, 16 apart. Its keys: Tab steps, Enter acts, Esc cancels; nothing but Esc acts until it arms.
import QtQuick
import QtQuick.Effects
import qs.services.polkit
import qs.services.state

Rectangle {
    id: card

    // The dialog is up on this card's monitor.
    property bool up: false
    property bool detailsOpen: false
    // The keyboard's stop: "field", "details", "user:<uid>", "cancel",
    // "authenticate". The ring shows on any but the field.
    property string focusKey: "field"
    // As the pairing card: nothing answers until 600 ms pass with no key
    // and no click (every key or press before that restarts the wait), and
    // arming empties the field, so typing meant for another window never
    // becomes a try. Esc cancels at any time; Space never presses a button.
    property bool armed: false

    readonly property var request: Polkit.current
    readonly property var stops: {
        const users = request && request.identities.length > 1 ? request.identities.map(u => "user:" + u.uid) : [];
        const buttons = Polkit.busy ? [] : Polkit.asked ? ["cancel", "authenticate"] : ["cancel"];
        return ["field", "details"].concat(users, buttons);
    }

    function disarm() {
        armed = false;
        arm.restart();
    }

    function step(dir) {
        const i = Math.max(0, stops.indexOf(focusKey));
        focusKey = stops[(i + dir + stops.length) % stops.length];
        if (focusKey === "field")
            field.focusField();
        else
            keys.forceActiveFocus();
    }

    function act() {
        if (focusKey === "details")
            detailsOpen = !detailsOpen;
        else if (focusKey === "cancel")
            Polkit.cancel();
        else if (focusKey === "authenticate")
            field.submit();
        else if (focusKey.startsWith("user:"))
            Polkit.pick(Number(focusKey.substring(5)));
    }

    width: 460
    height: column.implicitHeight + 48
    radius: 34
    color: Theme.sheet
    border.width: 1
    border.color: Theme.line

    Accessible.role: Accessible.Dialog
    Accessible.name: "Authentication"

    onUpChanged: {
        if (!up)
            return;
        detailsOpen = false;
        focusKey = "field";
        disarm();
        Qt.callLater(field.focusField);
    }

    Timer {
        id: arm

        interval: 600
        onTriggered: {
            card.armed = true;
            field.clear();
        }
    }

    RectangularShadow {
        anchors.fill: parent
        z: -1
        radius: card.radius
        blur: 80
        offset.y: 24
        color: Theme.shadow
    }

    Item {
        id: keys

        // A held Esc or Enter repeats: only its first press acts.
        Keys.onPressed: event => {
            if (event.isAutoRepeat && [Qt.Key_Escape, Qt.Key_Return, Qt.Key_Enter].includes(event.key))
                event.accepted = true;
            else if (event.key === Qt.Key_Escape)
                Polkit.pressEscape();
            else if (!card.armed)
                card.disarm();
            else if (event.key === Qt.Key_Tab)
                card.step(1);
            else if (event.key === Qt.Key_Backtab)
                card.step(-1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                card.act();
            else
                return;
            event.accepted = true;
        }
    }

    // Over everything on the card, seeing every press first: until the card
    // arms a press only restarts the wait; then it passes through.
    MouseArea {
        anchors.fill: parent
        z: 1
        onPressed: mouse => {
            mouse.accepted = !card.armed;
            if (!card.armed)
                card.disarm();
        }
    }

    Column {
        id: column

        x: 24
        y: 24
        width: card.width - 48
        spacing: 16

        PolkitHead {
            width: parent.width
            title: Polkit.title
            text: Polkit.text
        }

        PolkitDetails {
            width: parent.width
            open: card.detailsOpen
            focused: card.focusKey === "details"
            rows: Polkit.details
            onToggled: card.detailsOpen = !card.detailsOpen
        }

        IdentityRow {
            width: parent.width
            focusKey: card.focusKey
        }

        PolkitField {
            id: field

            width: parent.width
            armed: card.armed
            onStep: dir => card.step(dir)
            onEarly: card.disarm()
        }

        PolkitButtons {
            width: parent.width
            focusKey: card.focusKey
            onAuthenticate: field.submit()
        }
    }
}
