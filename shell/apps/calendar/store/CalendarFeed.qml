// Tells the helper what its derived view needs from the island: the shown accounts and calendars, the dev clock offset and Do Not Disturb.
import QtQuick
import Quickshell
import qs.services.state
import qs.services.system

// PROTOCOL.md, "View": `view` when what the model shows changes, `clock`
// and the `dnd` op when they change, and all three again after each
// start of the helper (`send`, from CalendarStore's `ready`).
Scope {
    id: feed

    required property var core
    required property var model

    readonly property string shownKey: JSON.stringify([model.shown, model.complete])

    // Clock and DND first: the `view` is the first look with events.
    function send() {
        sendClock();
        sendShown();
    }

    function sendShown() {
        core.request("view", {
            accounts: model.shown,
            complete: model.complete
        }, null);
    }

    function sendClock() {
        core.request("clock", {
            offset: Clock.offset
        }, null);
        core.request("live", {
            op: "dnd",
            on: IslaState.dnd
        }, null);
    }

    onShownKeyChanged: {
        if (core.available)
            sendShown();
    }

    Connections {
        target: Clock

        function onOffsetChanged() {
            feed.sendClock();
        }
    }

    Connections {
        target: IslaState

        function onDndChanged() {
            feed.sendClock();
        }
    }
}
