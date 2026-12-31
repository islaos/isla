pragma ComponentBehavior: Bound

// The pairing card (isla-system's agent asks): the island grows over the scrim into the question, the code or its field, Decline and Accept; Esc, a click outside and the timeout decline.
import QtQuick
import qs.panel.hub
import qs.pill
import qs.services.bluetooth
import qs.services.state
import qs.ui
import "pairing.js" as Copy
import "../services/bluetooth/names.js" as Names

// The concept's PairingCard: card 420, padding 24 20 20, sections 16 apart
// (PairingBody lays them out). Ranked 110, above everything else on the island (app
// views 95, the launcher and the share picker 100): BlueZ waits on the
// answer and the island draws it itself, so no web view can imitate it.
// Keys meant for another window must never answer it:
// - a pairing the island started takes the keyboard; one a device started
//   takes it only once the card is clicked (the foot says so);
// - nothing answers until 600 ms pass with no key (`armed`): every key
//   before that restarts the wait, and arming clears the field and the
//   ring; Esc declines at any time;
// - Space never presses a button, only Enter does, on a ring a key showed.
// The request's words stay through the card's exit; its code does not
// (read live from Pairing, which drops it with the answer), and the field
// clears as the request ends.
Activity {
    id: view

    required property string screenName

    // The request as it arrived (its words stay through the card's exit).
    property var asked: null
    readonly property int requestId: asked?.request ?? -1
    readonly property alias clicked: guard.clicked
    readonly property alias armed: guard.armed
    readonly property alias field: body.field
    readonly property var request: Pairing.current
    readonly property bool live: request !== null && request.request === requestId
    readonly property var words: Copy.copy(asked?.kind ?? "", Names.isolate(asked?.name ?? ""), asked?.service ?? "")
    readonly property bool canAccept: words.entry === 0 || Copy.complete(field.text, words.entry)
    readonly property int buttonStops: words.display || !canAccept ? 1 : 2
    readonly property bool fieldStop: keys.indexIn("field") === 0

    function take(r) {
        asked = r;
        guard.clicked = false;
        body.foot.restart();
        guard.disarm();
        if (shown)
            focusFirst();
    }

    function rearm() {
        guard.disarm();
        focusFirst();
    }

    function focusFirst() {
        if (words.entry > 0)
            field.focusField();
        else
            guard.focusKeys();
    }

    // The answer; the field empties with it.
    function finish(accept) {
        if (!live)
            return;
        const pin = accept && words.entry > 0 ? field.text : "";
        field.clear();
        keys.reset();
        Pairing.answer(requestId, accept, pin);
    }

    function accept() {
        if (canAccept && armed)
            finish(true);
    }

    function decline() {
        finish(false);
    }

    // The field hands the keys to the buttons: Decline going on, the last
    // button going back.
    function leaveField(dir) {
        keys.on = true;
        keys.sectionName = "buttons";
        keys.index = dir > 0 ? 0 : buttonStops - 1;
        guard.focusKeys();
    }

    name: "pairing" // i18n: not text
    priority: 110
    covers: true
    keyboard: (asked?.started ?? false) || clicked
    radius: 34
    wanted: request !== null && Pairing.screen === screenName
    implicitWidth: 420
    implicitHeight: body.implicitHeight
    onDismissRequested: decline()
    onRequestChanged: {
        if (request !== null && request.request !== requestId)
            take(request);
    }
    onLiveChanged: if (!live)
        field.clear()
    onShownChanged: if (shown)
        rearm()
    onKeyboardChanged: if (keyboard && shown)
        rearm()
    onFieldStopChanged: if (fieldStop)
        field.focusField()

    PairingGuard {
        id: guard

        anchors.fill: parent
        z: 1
        onDeclined: view.decline()
        onForwarded: event => keys.pressed(event)
        onArmedNow: {
            keys.reset();
            view.field.clear();
        }
    }

    HubKeys {
        id: keys

        sections: [keys.group("field", view.words.entry > 0 ? 1 : 0, 1, () => view.field.focusField()), keys.group("buttons", view.buttonStops, 2, i => i === 0 ? view.decline() : view.accept())]
    }

    // Tells the island whether the card holds the keyboard (see PairingGuard).
    PairingGrab {
        shown: view.shown
        keyboard: view.keyboard
    }

    PairingBody {
        id: body

        width: view.width
        shown: view.shown
        words: view.words
        code: view.live ? view.request.code : ""
        keyboard: view.keyboard
        armed: view.armed
        canAccept: view.canAccept
        buttonFocus: keys.indexIn("buttons")
        onSubmitted: view.accept()
        onDeclined: view.decline()
        onAccepted: view.accept()
        onEarly: guard.disarm()
        onLeave: dir => view.leaveField(dir)
    }
}
