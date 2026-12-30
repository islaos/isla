// The isla-calendar helper process: routes its events to the model and, on the ready handshake, starts the poll and tells the store to feed and sync.
import Quickshell
import qs.services.core
import qs.services.state

CoreProcess {
    id: process

    // CalendarModel (events in, `fake` and `helperReady` out) and CalendarDev (the first-sync delay).
    required property var model
    required property var devHooks
    required property int pollSeconds

    // The helper said ready and is polling: the store sends its feed and starts the accounts.
    signal handshake

    allowed: IslaState.appsEnabled.calendar
    held: !IslaState.file.settled
    binary: Quickshell.env("ISLA_CALENDAR_BIN") || "isla-calendar" // i18n: not text
    name: "isla-calendar" // i18n: not text
    onEvent: m => {
        if (m.event !== "ready")
            return model.handle(m);
        model.fake = !!m.fake;
        model.helperReady = true;
        devHooks.applyDelay();
        process.markReady();
        process.request("poll", {
            seconds: pollSeconds
        }, null);
        handshake();
    }
    onStopped: model.clear()
}
