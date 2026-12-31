// The account mark (mock .c-acct): the event's account glyph, 13 px in ink faint, drawn only with two or more accounts.
import QtQuick
import qs.services.calendar
import qs.services.state
import qs.ui

// `event` gives the glyph (accountGlyph); `force` draws it with one account
// too (the peek's overlap line, the RSVP line); `strong` raises it to ink
// dim (a cross-account overlap).
Glyph {
    property var event: null
    property string glyphText: event && event.accountGlyph ? event.accountGlyph : String.fromCodePoint(0xF0814)
    property bool force: false
    property bool strong: false

    visible: event !== null && (force || Calendar.multiAccount)
    size: 13
    color: strong ? Theme.inkDim : Theme.inkFaint
    text: glyphText
    Accessible.name: event ? qsTrId("glances.accountMark.account").arg(event.accountLabel || "") : ""
}
