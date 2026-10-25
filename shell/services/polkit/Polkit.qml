pragma Singleton

// The polkit agent's request on the island (isla-system's agent): what it asks, the helper's prompt and messages, the user's answers, and the monitor its dialog shows on.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.bluetooth
import qs.services.core
import qs.services.power
import qs.services.state
import "polkit.js" as Words

// packages/isla-system/PROTOCOL.md, "Polkit". isla-system queues
// polkitd's requests and sends one at a time (`polkitRequest`); it ends
// with `polkitEnd`. The password goes out through submit() and nowhere
// else, only while the helper asks: it is never kept in a property here,
// never logged, and the field clears on every submit and every failure
// (`cleared`). A request waits off screen while a pairing card is up, or
// the session countdown before it runs (their own focus grabs would end
// on its, declining or cancelling them); a countdown that runs may itself
// be what asks. It also waits while the session is locked (logind's
// LockedHint, from isla-lock): the lock covers every surface anyway, and
// the dialog then takes no scrim, grab or keyboard behind it; it shows,
// armed afresh, once the session unlocks. A lock that comes while the
// dialog is up takes the keyboard, which ends the dialog's focus grab, and
// that cancels the request as a click elsewhere does (polkitd hears
// Cancelled; the program may ask again). A request that fails before any
// password stays on screen with its error until dismissed (`failed`).
Singleton {
    id: root

    // modules.isla.polkit.enable: isla-system serves the agent only then.
    readonly property bool enabled: Quickshell.env("ISLA_POLKIT") === "1"

    // {request, title, message, action, program, pid, ancestry,
    // identities: [{uid, name, fullName, me}]}, or null.
    property var current: null
    property int identity: -1
    property string prompt: ""
    property bool echo: false
    // The helper waits for a response.
    property bool asked: false
    // A response is being checked.
    property bool busy: false
    // The request ended before any password (the helper could not start,
    // or PAM refused first): only Close is left.
    property bool failed: false
    property string error: ""
    // PAM's own words: an error (shown with the next failure, or alone),
    // or information.
    property string pamError: ""
    property string notice: ""
    property string screen: ""
    property bool registered: false
    // The dialog's QQuickWindow by monitor, for the dev frame timing
    // (isladevframes, `polkit@<monitor>`).
    property var overlays: ({})
    // The island's window by monitor (DeckFocus), for a dialog whose grab
    // lets the island in (PolkitWindow).
    property var islands: ({})
    // The dialog's windows mapped now (PolkitWindow), which a grab given
    // back after the dialog waits for.
    property int mapped: 0

    readonly property bool held: Pairing.current !== null || (Session.action !== "" && !Session.running) || IslaSystem.locked
    readonly property bool shown: current !== null && !held
    readonly property var origin: current ? Words.origin(current.ancestry, Hyprland.toplevels.values) : null
    readonly property string errorLine: error !== "" ? error : pamError
    readonly property var user: current ? current.identities.find(u => u.uid === identity) ?? null : null
    readonly property string placeholder: Words.placeholder(prompt)
    // The app the request came from: the program of the nearest window in
    // its ancestry (the kernel's name for it), or that window's desktop
    // entry's name when isla-system says the entry runs that very program
    // (`entryApp`; a window's class is only the app's own claim).
    property string entryApp: ""
    readonly property string app: entryApp !== "" ? entryApp : origin ? origin.name : ""
    readonly property string title: current ? Words.title(current) : ""
    readonly property string text: Words.text(app)

    // A user choice's label: the login made safe, "(you)" for this user.
    function login(user) {
        return Words.login(user);
    }

    // The Details block: [label, value, monospace].
    readonly property var details: current ? [["Action", current.action, true], ["Program", current.program || "Unknown", true], ["Process", Words.process(current.pid, origin), true], ["Identity", Words.identity(user), false]] : []

    function mapDialog(on) {
        mapped = Math.max(0, mapped + (on ? 1 : -1));
    }

    function registerIsland(screenName, window) {
        const next = Object.assign({}, islands);
        if (window)
            next[screenName] = window;
        else
            delete next[screenName];
        islands = next;
    }

    // The field must empty: a submit went out, a try failed, the request
    // changed.
    signal cleared

    function register(screenName, window) {
        overlays = Object.assign({}, overlays, {
            [screenName]: window
        });
    }

    // Sends `text` (the field's) as the response; false when it did not go
    // (empty, or the helper is not asking yet), so the field keeps its
    // text. The field empties once isla-system took it (`cleared`); a
    // `notAsked` (the helper stopped asking first) leaves it, to send again
    // at the next prompt.
    function submit(text) {
        if (current === null || !asked || busy || failed || !IslaSystem.available)
            return false;
        if (text === "") {
            error = "Type your password to allow it.";
            return false;
        }
        const id = current.request;
        busy = true;
        asked = false;
        error = "";
        pamError = "";
        notice = "";
        IslaSystem.request("polkitAnswer", {
            request: id,
            response: text
        }, (ok, code) => {
            if (root.current === null || root.current.request !== id)
                return;
            if (ok) {
                root.cleared();
                return;
            }
            root.busy = false;
            if (code === "notAsked")
                return;
            root.error = "Could not check the password. Try again.";
            root.cleared();
        });
        return true;
    }

    // Cancel, Close, a click outside: ends the request, or dismisses one
    // that failed (isla-system then lets the next one through).
    function cancel() {
        if (current === null)
            return;
        IslaSystem.request("polkitCancel", {
            request: current.request
        }, null);
        end();
    }

    // Esc: as cancel(), except in the first 600 ms of a card that came
    // right after another, so a quick second Esc meant for the first one
    // never ends it too.
    function pressEscape() {
        if (!escGuard.running)
            cancel();
    }

    // Authenticate as another of the request's users: the helper starts
    // again for them.
    function pick(uid) {
        if (current === null || uid === identity || busy || failed)
            return;
        identity = uid;
        asked = false;
        error = "";
        pamError = "";
        cleared();
        IslaSystem.request("polkitIdentity", {
            request: current.request,
            uid: uid
        }, null);
    }

    function begin(m) {
        screen = IslaState.targetScreen("");
        identity = m.identity;
        prompt = "";
        echo = false;
        asked = false;
        busy = false;
        failed = false;
        error = "";
        pamError = "";
        notice = "";
        entryApp = "";
        current = m;
        if (Date.now() - endedAt < 1000)
            escGuard.restart();
        // The windows' pids, for the origin (Words.origin).
        Hyprland.refreshToplevels();
        cleared();
    }

    function end() {
        if (current !== null)
            endedAt = Date.now();
        current = null;
        asked = false;
        busy = false;
        failed = false;
        error = "";
        pamError = "";
        notice = "";
        entryApp = "";
        cleared();
    }

    // Asks isla-system whether the origin window's desktop entry runs the
    // origin's own program (full resolved paths); only then its name shows.
    function resolveOrigin() {
        const o = origin;
        entryApp = "";
        const entry = o && o.klass ? DesktopEntries.heuristicLookup(o.klass) : null;
        if (!entry || !entry.command || entry.command.length === 0 || !o.exe)
            return;
        const id = current.request;
        IslaSystem.request("polkitResolve", {
            command: String(entry.command[0]),
            exe: o.exe
        }, (ok, result) => {
            const same = root.current !== null && root.current.request === id && root.origin && root.origin.exe === o.exe;
            if (ok && result.same && same)
                root.entryApp = entry.name;
        });
    }

    // The origin binding re-runs as windows come and go: resolve again only
    // when it names another process, program or class.
    readonly property string originKey: current && origin ? [current.request, origin.pid, origin.exe, origin.klass].join("\u0000") : ""
    onOriginKeyChanged: resolveOrigin()

    // When the last request ended, for the Esc guard.
    property real endedAt: 0

    Timer {
        id: escGuard

        interval: 600
    }

    // The request ended before any password: the card stays with why.
    function fail(reason) {
        failed = true;
        asked = false;
        busy = false;
        error = pamError !== "" ? pamError : Words.failure(reason);
        pamError = "";
        cleared();
    }

    function mine(m) {
        return current !== null && m.request === current.request;
    }

    function handle(m) {
        if (m.event === "polkitRequest")
            begin(m);
        else if (!mine(m))
            return;
        else if (m.event === "polkitPrompt") {
            prompt = m.prompt;
            echo = m.echo === true;
            asked = true;
            busy = false;
        } else if (m.event === "polkitMessage") {
            if (m.error)
                pamError = m.text;
            else
                notice = m.text;
        } else if (m.event === "polkitFailed") {
            busy = false;
            error = Words.failed(pamError);
            pamError = "";
            cleared();
        } else if (m.event === "polkitEnd") {
            if (m.result === "failed")
                fail(m.reason ?? "");
            else
                end();
        }
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "polkitAgent")
                root.registered = m.registered === true;
            else if (m.event.startsWith("polkit"))
                root.handle(m);
        }

        function onStopped() {
            root.registered = false;
            root.end();
        }
    }
}
