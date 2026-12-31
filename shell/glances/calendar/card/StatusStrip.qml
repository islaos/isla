// One status strip on top of the Agenda card: offline (Try again), an account to sign in again, blocked by its admin, or read only (ICS).
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.services.state
import qs.ui
import "session/agenda-events.js" as Events
import "../widgets/fmt.js" as Fmt

// 46 tall, radius 23, padding 0 8 0 14 (0 14 without a button), gap 10,
// glyph 17; title 13 bold ink over an 11.5 px faint line. The account
// problems are tinted with danger at 0.12, their glyph in danger.
Rectangle {
    id: strip

    // "offline" | "reauth" | "blocked" | "ics"
    property string kind
    property var notice: Calendar.notice
    property bool busy: false

    signal accountCard(string kind, string accountId)

    readonly property bool warn: kind === "reauth" || kind === "blocked"
    readonly property string label: notice && notice.account ? notice.account : ""
    readonly property string accountId: notice && notice.accountId ? notice.accountId : ""

    function subline() {
        if (kind === "offline") {
            const at = notice && notice.kind === "offline" && notice.at ? notice.at : new Date(AgendaClock.now);
            return qsTrId("glances.statusStrip.showingDataFrom").arg(Fmt.hm(at));
        }
        if (kind === "reauth")
            return Events.accountEmail(Calendar.today, Calendar.tomorrow, accountId);
        if (kind === "blocked")
            return qsTrId("glances.statusStrip.thisAccountsEventsAreHidden");
        return qsTrId("glances.statusStrip.noReplyingToInvitesOr");
    }

    function act() {
        if (kind === "offline") {
            busy = true;
            spinFor.restart();
            Calendar.resolve("retry");
        } else if (kind === "reauth") {
            Calendar.resolve("reauth");
            accountCard("connect", accountId);
        } else if (kind === "blocked") {
            Calendar.resolve("options");
            accountCard("blocked", accountId);
        } else if (kind === "ics") {
            accountCard("ics", accountId);
        }
    }

    width: parent ? parent.width : 0
    height: Math.max(46, texts.implicitHeight + 14)
    radius: 23
    color: warn ? Qt.alpha(Theme.danger, 0.12) : Theme.fill

    Timer {
        id: spinFor

        interval: 1200
        onTriggered: strip.busy = false
    }

    // The ICS strip has no button (mock): the whole strip opens IcsSetup.
    MouseArea {
        anchors.fill: parent
        enabled: strip.kind === "ics"
        cursorShape: Qt.PointingHandCursor
        onClicked: strip.act()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: button.visible ? 8 : 14
        spacing: 10

        Glyph {
            size: 17
            color: strip.warn ? Theme.danger : Theme.inkDim
            text: strip.kind === "offline" ? CalGlyph.cloudOff : strip.kind === "reauth" ? CalGlyph.accountAlert : strip.kind === "blocked" ? CalGlyph.shieldAlert : CalGlyph.lockOutline
        }
        ColumnLayout {
            id: texts

            Layout.fillWidth: true
            spacing: 1

            CalText {
                Layout.fillWidth: true
                size: 13
                bold: true
                elide: Text.ElideRight
                text: {
                    if (strip.kind === "offline")
                        return qsTrId("glances.statusStrip.offline");
                    if (strip.kind === "reauth")
                        return qsTrId("glances.statusStrip.needsToSignInAgain").arg(strip.label);
                    if (strip.kind === "blocked")
                        return qsTrId("glances.statusStrip.blockedByTheAdministrator").arg(strip.label);
                    return qsTrId("glances.statusStrip.isReadOnlyIcs").arg(strip.label);
                }
            }
            CalText {
                Layout.fillWidth: true
                visible: text !== ""
                size: 11.5
                color: Theme.inkFaint
                elide: Text.ElideRight
                text: strip.subline()
            }
        }
        CalButton {
            id: button

            visible: strip.kind !== "ics"
            size: "sm"
            look: strip.kind === "reauth" ? "accent" : ""
            glyph: strip.kind === "offline" ? CalGlyph.refresh : ""
            spin: strip.busy
            text: strip.kind === "offline" ? qsTrId("glances.statusStrip.tryAgain") : strip.kind === "reauth" ? qsTrId("glances.statusStrip.signIn") : qsTrId("glances.statusStrip.seeOptions")
            onClicked: strip.act()
        }
    }
}
