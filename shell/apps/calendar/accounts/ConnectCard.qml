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
        picks = Object.assign({}, picks, {
            [id]: on
        });
    }

    function finish() {
        const changes = Rules.toggles(accounts, picks);
        if (!changes)
            return;
        changes.forEach(t => CalendarStore.setConnected(t.id, t.on));
        done();
    }

    function cancel() {
        return accountId !== "" ? done() : go("intro"); // i18n: not text
    }

    function accountsMoved() {
        if (reauthAccount) {
            if (reauthAccount.state === "ok")
                done();
            return;
        }
        const to = Rules.moved(step, Rules.signature(accounts) !== seen, accounts.length);
        if (to)
            go(to);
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
        title: qsTrId("calendar.connectCard.lookingForGoogleAccounts")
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
