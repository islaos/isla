// The NordVPN account: whether it is logged in, and the browser login, polled until it lands.
import QtQuick
import Quickshell
import "nordvpn.js" as Nord

// `nordvpn login` prints a URL and exits without opening it, so login()
// opens it. The browser hands its callback to the system's nordvpn://
// handler; the login only shows in `nordvpn account`, polled every 3 s for
// 5 minutes.
Scope {
    id: account

    // The CLI to run ("nordvpn", or the sandbox's fake).
    required property string cli

    // Whether the first check answered, its answer, and whether a browser
    // login is under way.
    property bool known: false
    property bool loggedIn: false
    property bool pending: false
    property real loginAt: 0

    // A login that printed no URL, with the CLI's message.
    signal failed(string message)

    function check() {
        if (!accountProc.running)
            accountProc.start(["account"]);
    }

    function login() {
        if (!loginProc.running)
            loginProc.start(["login"]);
    }

    // A command's output said the account is logged out.
    function loggedOut() {
        loggedIn = false;
        known = true;
    }

    // Known only from a clear answer: an error (no daemon, no network)
    // leaves the last one, so the card never asks to log in over it.
    CliProcess {
        id: accountProc

        cli: account.cli
        onDone: out => {
            if (Nord.loggedIn(out))
                account.pending = false;
            else if (!Nord.notLoggedIn(out))
                return;
            account.loggedIn = Nord.loggedIn(out);
            account.known = true;
        }
    }

    CliProcess {
        id: loginProc

        cli: account.cli
        onDone: (out, code) => {
            const url = Nord.loginUrl(out);
            if (url) {
                Qt.openUrlExternally(url);
                account.loginAt = Date.now();
                account.pending = true;
            } else if (code !== 0) {
                account.failed(Nord.errorLine(out));
            }
            account.check();
        }
    }

    Timer {
        interval: 3000
        running: account.pending
        repeat: true
        onTriggered: {
            if (Date.now() - account.loginAt > 5 * 60000)
                account.pending = false;
            else
                account.check();
        }
    }
}
