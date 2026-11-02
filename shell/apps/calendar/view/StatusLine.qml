// The app's 30 px status line: sync state (synced, offline, an account problem with its fix, syncing, signed out) and key hints.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.kit
import qs.services.state
import qs.services.system
import qs.ui
import "../core/dates.js" as Dates
import "kit/glyphs.js" as G

Item {
    id: status

    // The account to fix: Sign in (reauth) or See options (blocked).
    signal fixWanted(var account)

    readonly property var accounts: CalendarStore.connected
    readonly property var bad: accounts.filter(a => a.state !== "ok")
    readonly property int ago: CalendarStore.syncedAt ? Math.max(0, Math.round((Clock.now - CalendarStore.syncedAt) / 60000)) : 1
    readonly property string plural: accounts.length === 1 ? " account" : " accounts"
    // { glyph, text, warn, fix, after }
    readonly property var line: {
        const s = CalendarStore.status;
        if (s === "signedOut")
            return { glyph: G.calAccount, text: "No account connected" };
        if (s === "offline")
            return { glyph: G.wifiOff, text: "Offline · data from " + (CalendarStore.offlineSince ? Dates.hm(CalendarStore.offlineSince) : "--:--"), warn: true };
        if (s === "loading" || CalendarStore.refreshing)
            return { glyph: G.sync, text: "Syncing " + accounts.length + (accounts.length === 1 ? " account…" : " accounts…"), spin: true };
        if (bad.length)
            return problem(bad[0]);
        const syncText = ago === 0 ? "Synced now" : "Synced " + ago + " min ago";
        return { glyph: G.checkCircleOutline, text: syncText + " · " + accounts.length + plural };
    }

    function problem(a) {
        const texts = {
            reauth: a.label + " needs to sign in again",
            blocked: a.label + " blocked by the administrator",
            ics: a.label + " read only (ICS)"
        };
        return {
            glyph: a.state === "ics" ? G.rss : G.accountAlert,
            text: texts[a.state] || a.label + ": " + (a.reason || a.state),
            warn: a.state !== "ics",
            fix: a.state === "reauth" ? "Sign in" : a.state === "blocked" ? "See options" : "",
            account: a,
            after: "· synced " + ago + " min ago"
        };
    }

    height: 30

    Row {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Glyph {
            id: icon

            anchors.verticalCenter: parent.verticalCenter
            text: status.line.glyph
            size: 14
            color: status.line.warn ? Theme.danger : Theme.inkDim

            // Only while the line is on screen: on Qt's animation timer a
            // loop makes every window draw each frame (docs/qt.md), and
            // the calendar stays loaded, hidden, while it syncs.
            RotationAnimation on rotation {
                running: !!status.line.spin && icon.visible && !Theme.reducedMotion
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 1200
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: status.line.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: status.line.warn ? Theme.danger : Theme.inkDim
            renderType: Theme.textRendering
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: !!status.line.fix
            width: fixText.implicitWidth + 16
            height: 22
            radius: 11
            color: fixMouse.containsMouse ? Theme.fillHover : Theme.fill

            Text {
                id: fixText

                anchors.centerIn: parent
                text: status.line.fix || ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            MouseArea {
                id: fixMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: status.fixWanted(status.line.account)
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !!status.line.after
            text: status.line.after || ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        KeyHint {
            keys: ["N"]
            text: "New"
        }
        KeyHint {
            keys: ["G"]
            text: "Go to"
        }
        KeyHint {
            keys: ["/"]
            text: "Search"
        }
        KeyHint {
            keys: ["1", "2", "3"]
            text: "views"
        }
        KeyHint {
            keys: ["Esc"]
            text: "Close"
        }
    }
}
