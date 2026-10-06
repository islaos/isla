// The meeting live glance (rank 20): Calendar.meeting through its phases, its row, mini, card and quick actions.
import QtQuick
import qs.glances.call.parts
import qs.glances.kit
import qs.glances.meeting.live
import qs.services.calendar

// Available while Calendar.meeting is set (and for 4 s of its ended
// note). `attention` lights its pager dot while the waiting room waits
// behind an open view; `alert` pulses its bubble from T-2 to T+3. Quick
// actions (SPEC 4.4, Reunião): Entrar, Adiar 5 min, Não vou; in a call
// Copiar link do Meet and Abrir no navegador (actions.js; its "Saí da
// chamada" waits for a leave action in the Calendar provider); the
// conflict Escolher, Entrar na <first>, Decidir depois.
GlanceDef {
    readonly property bool alert: LiveMeeting.alert

    name: "meeting"
    label: "Reunião"
    glyph: LiveStyle.video
    liveRank: 20
    available: LiveMeeting.shown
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
        const m = LiveMeeting;
        const title = m.event ? m.event.title : "";
        if (m.phase === "call")
            return {
                glyph: LiveStyle.video,
                text: title + ", ",
                bold: m.elapsed
            };
        if (m.phase === "conflict")
            return {
                glyph: LiveStyle.calendarAlert,
                text: "2 reuniões às ",
                bold: m.start
            };
        if (m.lead < 0)
            return {
                glyph: LiveStyle.clockAlert,
                text: title + ", começou há ",
                bold: LiveStyle.clockText(m.lead)
            };
        return {
            glyph: LiveStyle.video,
            text: title + " às ",
            bold: m.start
        };
    }

    function actions(entry) {
        const m = LiveMeeting;
        const id = m.event ? m.event.id : "";
        if (m.phase === "call")
            return [
                {
                    label: "Copiar link do Meet",
                    glyph: LiveStyle.copy,
                    run: (deck, e) => m.copyLink()
                },
                {
                    label: "Abrir no navegador",
                    glyph: LiveStyle.openInNew,
                    run: (deck, e) => Qt.openUrlExternally(m.url)
                }
            ];
        if (m.phase === "conflict")
            return [
                {
                    label: "Escolher",
                    glyph: LiveStyle.swap,
                    run: (deck, e) => deck.open(e)
                },
                {
                    label: "Entrar na " + (m.event ? m.event.title : ""),
                    glyph: LiveStyle.videoOutline,
                    run: (deck, e) => Calendar.join(id)
                },
                {
                    label: "Decidir depois",
                    glyph: LiveStyle.clockOutline,
                    run: (deck, e) => Calendar.choose("later")
                }
            ];
        return [
            {
                label: "Entrar",
                glyph: LiveStyle.video,
                hint: "Meet",
                run: (deck, e) => Calendar.join(id)
            },
            {
                label: "Adiar 5 min",
                glyph: LiveStyle.snooze,
                run: (deck, e) => Calendar.snooze(id, 5)
            },
            {
                label: "Não vou",
                glyph: LiveStyle.cancel,
                run: (deck, e) => Calendar.decline(id)
            }
        ];
    }
}
