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

// HANDOFF "Slice 3", Pairing code: card 420, padding 24 20 20, sections 16
// apart; the code 36 bold; the buttons equal width 12 further down; the
// foot 12 under them. Ranked 110, above everything else on the island (app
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

    property int requestId: -1
    property string kind: ""
    property string deviceName: ""
    property string service: ""
    property bool started: false
    property bool clicked: false
    property bool armed: false
    readonly property var request: Pairing.current
    readonly property bool live: request !== null && request.request === requestId
    readonly property var words: Copy.copy(kind, Names.isolate(deviceName), service)
    readonly property bool canAccept: words.entry === 0 || Copy.complete(field.text, words.entry)
    readonly property int buttonStops: words.display || !canAccept ? 1 : 2
    readonly property bool fieldStop: keys.indexIn("field") === 0

    // Layout, top to bottom (HANDOFF; the concept's buttons sit 12 below
    // the section gap, its foot 12 below theirs).
    readonly property real middleY: 24 + head.implicitHeight + 16
    readonly property real middleHeight: words.code ? 48 : words.entry > 0 ? 40 : 0
    readonly property real buttonsY: middleY + (middleHeight > 0 ? middleHeight + 16 : 0) + 12
    readonly property real footY: buttonsY + 36 + 16 + 12

    function take(r) {
        requestId = r.request;
        kind = r.kind;
        deviceName = r.name;
        service = r.service;
        started = r.started;
        clicked = false;
        disarm();
        if (shown)
            focusFirst();
    }

    // Not armed; armed 600 ms after the last key or show.
    function disarm() {
        armed = false;
        arm.restart();
    }

    function focusFirst() {
        if (words.entry > 0)
            field.focusField();
        else
            gate.forceActiveFocus();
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

    function pressed(event) {
        if (event.key === Qt.Key_Escape)
            decline();
        else if (!armed)
            disarm();
        else if (event.key !== Qt.Key_Space)
            return keys.pressed(event);
        event.accepted = true;
    }

    // The field hands the keys to the buttons: Decline going on, the last
    // button going back.
    function leaveField(dir) {
        keys.on = true;
        keys.sectionName = "buttons";
        keys.index = dir > 0 ? 0 : buttonStops - 1;
        gate.forceActiveFocus();
    }

    name: "pairing"
    priority: 110
    covers: true
    keyboard: started || clicked
    radius: 34
    wanted: request !== null && Pairing.screen === screenName
    implicitWidth: 420
    implicitHeight: footY + foot.implicitHeight + 12 + 20
    onDismissRequested: decline()
    onRequestChanged: {
        if (request === null)
            requestId = -1;
        else if (request.request !== requestId)
            take(request);
    }
    onLiveChanged: if (!live)
        field.clear()
    onShownChanged: if (shown) {
        disarm();
        focusFirst();
    }
    onKeyboardChanged: if (keyboard && shown) {
        disarm();
        focusFirst();
    }
    onFieldStopChanged: if (fieldStop)
        field.focusField()

    Timer {
        id: arm

        interval: 600
        onTriggered: {
            view.armed = true;
            keys.reset();
            field.clear();
        }
    }

    HubKeys {
        id: keys

        sections: [keys.group("field", view.words.entry > 0 ? 1 : 0, 1, () => field.focusField()), keys.group("buttons", view.buttonStops, 2, i => i === 0 ? view.decline() : view.accept())]
    }

    // Holds the card's keys (HubKeys only decides what they do), so every
    // key passes the arming and Space checks first.
    Item {
        id: gate

        Keys.onPressed: event => view.pressed(event)
    }

    // Over everything on the card, seeing every press first. Until the card
    // arms a press does nothing but restart the wait (it never reaches
    // Decline, Accept or the field, and its release is this area's too);
    // once armed it passes through. Any click on a card a device started
    // gives it the keyboard. Only while the card is on screen: a hidden
    // Activity stays in the island body, under the pill, and this area
    // would otherwise eat the first press on the island after a start.
    MouseArea {
        anchors.fill: parent
        z: 1
        enabled: view.shown
        onPressed: mouse => {
            view.clicked = true;
            mouse.accepted = !view.armed;
            if (!view.armed)
                view.disarm();
        }
    }

    // Whether the card holds the keyboard (and so the island's focus grab,
    // whose end on an outside click declines it): the scrim then leaves
    // the click to the grab, so one click never declines two requests.
    Binding {
        when: view.shown
        target: Pairing
        property: "cardKeyboard"
        value: view.keyboard
        restoreMode: Binding.RestoreValue
    }

    Reveal {
        x: 20
        y: 24
        width: view.width - 40
        height: head.implicitHeight
        shown: view.shown
        delay: 80
        fromScale: 0.96

        PairingHead {
            id: head

            width: parent.width
            title: view.words.title
            text: view.words.text
        }
    }

    Reveal {
        x: 20
        y: view.middleY
        width: view.width - 40
        height: view.middleHeight
        shown: view.shown && view.middleHeight > 0
        delay: 120
        fromScale: 0.96

        PairingCode {
            width: parent.width
            visible: view.words.code
            value: view.live ? view.request.code : ""
        }

        CodeField {
            id: field

            width: parent.width
            visible: view.words.entry > 0
            length: view.words.entry
            placeholder: view.words.entry === 6 ? "Code" : "PIN"
            onSubmitted: view.accept()
            onEscaped: view.decline()
            onEarly: view.disarm()
            onLeave: dir => view.leaveField(dir)
        }
    }

    Reveal {
        x: 20
        y: view.buttonsY
        width: view.width - 40
        height: 36
        shown: view.shown
        delay: 160
        fromScale: 0.96

        PairingButtons {
            width: parent.width
            display: view.words.display
            canAccept: view.canAccept
            focusIndex: keys.indexIn("buttons")
            onDeclined: view.decline()
            onAccepted: view.accept()
        }
    }

    Reveal {
        x: 20
        y: view.footY
        width: view.width - 40
        height: foot.implicitHeight
        shown: view.shown
        delay: 200
        fromScale: 0.96

        Text {
            id: foot

            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            lineHeight: Math.round(18 * Theme.text)
            lineHeightMode: Text.FixedHeight
            text: view.words.foot + (view.keyboard ? "" : "\nClick the card to answer with the keyboard.")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
