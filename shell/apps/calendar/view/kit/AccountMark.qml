// The account mark after an event's title: its account's glyph, faint; only drawn with two or more accounts connected.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.ui
import "glyphs.js" as G

Glyph {
    id: mark

    // The event (calendar-provider shape: accountGlyph, accountId).
    required property var event

    size: 13
    color: Theme.inkFaint
    visible: CalendarStore.connected.length >= 2
    text: event.accountGlyph || (CalendarStore.account(event.accountId)?.kind === "workspace" ? G.briefcase : G.person)
}
