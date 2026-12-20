// The store's dev hooks (fake helper only): raw requests held while the first sync runs, and a fresh world.
import QtQuick

// A scene's fakeInvite or fakeState lands on synced accounts because
// requests wait while the status is "loading".
QtObject {
    id: dev

    // CalendarStore: fake, status. `core` is the helper, `model` the CalendarModel.
    required property var store
    required property var core
    required property var model
    // The world restarts (the accounts controller resets).
    signal reset

    property int delay: 0
    property var held: []

    // A raw request, cb(ok, result | { error }).
    function request(cmd, args, cb) {
        if (!store.fake)
            return cb && cb(false, {
                error: "notFake"
            });
        if (store.status === "loading")
            return held.push([cmd, args, cb]);
        core.request(cmd, args || {}, (ok, r, message) => cb && cb(ok, ok ? r : {
                error: r,
                message: message
            }));
    }

    // Sends what was held once the status leaves "loading".
    function flush() {
        const list = store.status === "loading" ? [] : held;
        held = store.status === "loading" ? held : [];
        for (const [cmd, args, cb] of list)
            request(cmd, args, cb);
    }

    // Helper restarted, settings back to a first run, live state and notices cleared; `delayMs` holds the first sync back (the loading skeletons).
    function restart(delayMs) {
        delay = delayMs || 0;
        held = [];
        model.clear();
        reset();
        core.restartNow();
    }

    // The helper said ready: apply the held first-sync delay.
    function applyDelay() {
        if (delay > 0)
            core.request("fakeDelay", {
                ms: delay
            }, null);
        delay = 0;
    }
}
