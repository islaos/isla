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
    readonly property bool enabled: Quickshell.env("ISLA_POLKIT") === "1" // i18n: not text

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
    // The dialog's and the island's windows by monitor and the dialog
    // windows mapped now (PolkitWindows).
    property alias overlays: windows.overlays
    property alias islands: windows.islands
    property alias mapped: windows.mapped

    readonly property bool held: Pairing.current !== null || (Session.action !== "" && !Session.running) || IslaSystem.locked
    readonly property bool shown: current !== null && !held
    readonly property var origin: org.origin
    readonly property string errorLine: error !== "" ? error : pamError
    readonly property var user: current ? current.identities.find(u => u.uid === identity) ?? null : null
    readonly property string placeholder: Words.placeholder(prompt)
    // The app the request came from (PolkitOrigin): the nearest window's
    // desktop entry name when isla-system says it runs that program.
    property alias entryApp: org.entryApp
    readonly property string app: org.app
    readonly property string title: current ? Words.title(current) : ""
    readonly property string text: Words.text(app)

    // A user choice's label: the login made safe, "(you)" for this user.
    function login(user) {
        return Words.login(user);
    }

    // The Details block: [label, value, monospace].
    readonly property var details: current ? [[qsTrId("polkit.polkit.action"), current.action, true], [qsTrId("polkit.polkit.program"), current.program || qsTrId("polkit.polkit.unknown"), true], [qsTrId("polkit.polkit.process"), Words.process(current.pid, origin), true], [qsTrId("polkit.polkit.identity"), Words.identity(user), false]] : []

    function mapDialog(on) {
        windows.mapDialog(on);
    }

    function registerIsland(screenName, window) {
        windows.registerIsland(screenName, window);
    }

    function register(screenName, window) {
        windows.register(screenName, window);
    }

    // The field must empty: a submit went out, a try failed, the request
    // changed.
    signal cleared

    // The user's answers (PolkitAnswers): the password, Cancel and Esc,
    // and another identity.
    function submit(text) {
        return answers.submit(text);
    }

    function cancel() {
        answers.cancel();
    }

    function pressEscape() {
        answers.pressEscape();
    }

    function pick(uid) {
        answers.pick(uid);
    }

    // A request starts or ends: nothing asked, checked or said yet.
    function reset() {
        asked = false;
        busy = false;
        failed = false;
        error = "";
        pamError = "";
        notice = "";
        entryApp = "";
        cleared();
    }

    function begin(m) {
        screen = IslaState.targetScreen("");
        identity = m.identity;
        prompt = "";
        echo = false;
        answers.started();
        current = m;
        // The windows' pids, for the origin (Words.origin).
        Hyprland.refreshToplevels();
        reset();
    }

    function end() {
        if (current !== null)
            answers.ended();
        current = null;
        reset();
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

    PolkitAnswers {
        id: answers

        polkit: root
    }

    PolkitWindows {
        id: windows
    }

    PolkitOrigin {
        id: org

        request: root.current
    }

    PolkitFeed {
        polkit: root
    }
}
