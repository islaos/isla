// The connect card: sign in through GNOME Online Accounts (intro, scan, waiting, found, none) and the re-auth wait.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.accounts.connect
import qs.apps.calendar.accounts.parts
import "accounts.js" as Rules

// With `accountId` set it is the re-auth wait for that account and closes
// (done) once the account is back to "ok". The waiting step advances only
// when CalendarStore.accounts changes (GOA's D-Bus signals), never on a
// timer. Done connects the switched accounts; the host then shows the
// first sync's skeleton through Calendar.status.
CardFrame {
    id: card

    devName: "connect"

    property string accountId: ""
    property string step: accountId !== "" ? "waiting" : "intro"
    property var picks: ({})
    // The accounts as they were when the wait began.
    property string seen: ""
    property bool scanned: false
    readonly property var accounts: CalendarStore.accounts || []
    readonly property var reauthAccount: accountId !== "" ? Rules.byId(accounts, accountId) : null

    function go(next) {
        if (step === next)
            return;
        step = next;
        rise();
    }

    function openGoa() {
        CalendarStore.openPanel("");
        seen = Rules.signature(accounts);
        go("waiting");
    }

    function scan() {
        scanned = false;
        go("scan");
        scanTimer.restart();
        CalendarStore.scan(() => {
            card.scanned = true;
            card.settleScan();
        });
    }

    function settleScan() {
        if (step === "scan" && scanned && !scanTimer.running)
            go(accounts.length > 0 ? "found" : "none");
    }

    function pick(id, on) {
        const next = Object.assign({}, picks);
        next[id] = on;
        picks = next;
    }

    function finish() {
        const chosen = accounts.filter(a => a.state !== "calendarOff" && picks[a.id] !== false);
        if (chosen.length === 0)
            return;
        for (const a of accounts) {
            const on = chosen.indexOf(a) >= 0;
            if (on !== a.connected)
                CalendarStore.setConnected(a.id, on);
        }
        done();
    }

    function cancel() {
        if (accountId !== "")
            done();
        else
            go("intro");
    }

    function accountsMoved() {
        if (reauthAccount) {
            if (reauthAccount.state === "ok")
                done();
            return;
        }
        const changed = Rules.signature(accounts) !== seen;
        if (step === "waiting" && changed && accounts.length > 0)
            go("found");
        else if (step === "none" && accounts.length > 0)
            go("found");
    }

    Keys.onEscapePressed: step === "waiting" ? cancel() : done()
    Keys.onReturnPressed: enterPressed()
    Keys.onEnterPressed: enterPressed()

    function enterPressed() {
        if (step === "intro" || step === "none")
            openGoa();
        else if (step === "found")
            finish();
    }

    Connections {
        target: CalendarStore

        function onAccountsChanged() {
            card.accountsMoved();
        }
    }

    Timer {
        id: scanTimer

        interval: 700
        onTriggered: card.settleScan()
    }

    IntroStep {
        width: parent.width
        visible: card.step === "intro"
        onOpenGoa: card.openGoa()
        onScan: card.scan()
    }
    StepHead {
        width: parent.width
        visible: card.step === "scan"
        glyph: Icons.loading
        spin: true
        title: "Looking for Google accounts…"
    }
    WaitingStep {
        width: parent.width
        visible: card.step === "waiting"
        account: card.reauthAccount
        onReopen: CalendarStore.openPanel(card.accountId)
        onCancel: card.cancel()
    }
    FoundStep {
        width: parent.width
        visible: card.step === "found"
        accounts: card.accounts
        picks: card.picks
        onToggled: (id, on) => card.pick(id, on)
        onEnable: id => CalendarStore.openPanel(id)
        onFinish: card.finish()
        onOpenGoa: CalendarStore.openPanel("")
    }
    NoneStep {
        width: parent.width
        visible: card.step === "none"
        onOpenGoa: card.openGoa()
        onScan: card.scan()
    }
}
