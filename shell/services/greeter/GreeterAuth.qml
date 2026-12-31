pragma Singleton

// The greeter's sign-in: one greetd conversation for the one user, the same surface as the lock's LockAuth (busy, failure, tries, message, prompts, submit) so the lock's password form serves both, and the launch of the session.
import QtQuick
import Quickshell
import Quickshell.Services.Greetd

// greetd's IPC (Quickshell.Services.Greetd): createSession(user) starts a
// PAM conversation; each authMessage is a prompt (responseRequired, which
// respond() answers) or a note; authFailure ends it, and a new session
// starts soon after a submit's failure (GreeterRestart; greetd allows one
// at a time);
// readyToLaunch means the password was right: `succeeded` plays the
// leaving motion, then launch() starts the session, which ends the
// greeter. ISLA_GREETER_USER names the user, ISLA_GREETER_CMD the session
// command (start-hyprland), both set by modules/greeter. ISLA_GREETER_MOCK=1
// swaps greetd for GreetdMock (the sandbox).
Singleton {
    id: root

    readonly property string user: GreeterUsers.current
    readonly property string name: GreeterUsers.person.name
    readonly property bool mocked: Quickshell.env("ISLA_GREETER_MOCK") === "1" // i18n: not text
    readonly property var link: mocked ? mock : Greetd
    readonly property var command: (Quickshell.env("ISLA_GREETER_CMD") || "start-hyprland").trim().split(/\s+/) // i18n: not text

    property bool busy: false
    property string failure: ""
    property int tries: 0
    property string message: ""
    property bool messageIsError: false
    property bool ready: false
    property int prompts: 0
    property bool waiting: false
    property bool restarting: false
    property bool leaving: false

    signal succeeded
    signal prompted

    function begin() {
        if (!mocked && !Greetd.available) {
            console.warn("isla-greeter: no greetd socket"); // i18n: not text
            failure = "error";
            return;
        }
        if (restart.settling || link.state !== GreetdState.Inactive)
            return;
        prompts = 0;
        message = "";
        messageIsError = false;
        link.createSession(user);
    }

    // False when no prompt waits: the field keeps the password and
    // `prompted` asks for it once one does.
    function submit(password) {
        if (password === "")
            return false;
        if (!ready) {
            waiting = true;
            begin();
            return false;
        }
        waiting = false;
        ready = false;
        busy = true;
        failure = "";
        message = "";
        link.respond(password);
        return true;
    }

    function clearFailure() {
        if (!busy && !messageIsError)
            failure = "";
    }

    function switchTo(id) {
        GreeterUsers.choose(id);
        ready = false;
        busy = false;
        failure = "";
        if (link.state === GreetdState.Inactive) {
            restart.soon();
        } else {
            restarting = true;
            link.cancelSession();
        }
    }

    function launch() {
        GreeterUsers.remember();
        link.launch(command, ["XDG_SESSION_TYPE=wayland", "XDG_SESSION_DESKTOP=Hyprland", "XDG_CURRENT_DESKTOP=Hyprland"], true); // i18n: not text
    }

    function onMessage(text, isError, asks) {
        if (asks) {
            prompts++;
            busy = false;
            ready = true;
            restart.reset();
            prompted();
        }
        const own = asks && prompts === 1;
        message = own ? "" : text.trim();
        messageIsError = !own && isError;
    }

    function onFailure() {
        if (leaving)
            return restart.fresh();
        const submitted = busy;
        busy = false;
        ready = false;
        failure = submitted ? "wrong" : "error";
        if (submitted) {
            tries++;
            restart.soon();
        } else {
            restart.later();
        }
    }

    Component.onCompleted: begin()

    GreetdMock {
        id: mock
    }

    GreeterRestart {
        id: restart

        onDue: root.begin()
    }

    GreeterEvents {
        auth: root
        link: root.link
        restart: restart
    }
}
