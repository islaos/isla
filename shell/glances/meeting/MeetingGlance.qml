// The meeting live glance (rank 20): Calendar.meeting through its phases, its row, mini, card and quick actions.
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.kit
import qs.glances.meeting.live
import qs.services.calendar
import "menu.js" as Menu

// Available while Calendar.meeting is set (and for 4 s of its ended
// note). `attention` lights its pager dot while the card waits behind an
// open view; `alert` pulses its bubble from T-2 to T+3. Quick actions
// (SPEC 6.2) come from menu.js. A click opens the card (the waiting room
// or the choice), except in a call (the Agenda card, as the mock) and on
// the ended note (dismissed at once).
GlanceDef {
    readonly property bool alert: LiveMeeting.alert

    name: "meeting" // i18n: not text
    label: qsTrId("glances.meetingGlance.meeting")
    glyph: CalGlyph.video
    liveRank: 20
    // SPEC 6.2: with the calendar as a bubble the escalation lives there.
    available: LiveMeeting.shown && !LiveMeeting.calendarBubbled
    attention: LiveMeeting.attention
    row: Component {
        MeetingRow {}
    }
    mini: Component {
        MeetingMini {}
    }
    card: Component {
        MeetingCard {}
    }

    function menuHead(entry) {
        return Menu.head(LiveMeeting, CalGlyph);
    }

    function actions(entry) {
        return Menu.rows(LiveMeeting, Calendar, CalGlyph);
    }

    function activate(deck, entry) {
        if (LiveMeeting.phase === "ended") {
            LiveMeeting.expired = true;
            return true;
        }
        if (LiveMeeting.phase === "call") {
            deck.open({
                key: "calendar",
                id: "calendar",
                kind: "glance",
                data: null
            });
            return true;
        }
        return false;
    }
}
