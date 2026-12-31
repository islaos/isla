// The detail's ⋮ menu: Abrir no navegador, Copiar link do evento, Duplicar (not for read-only events).
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import "../compose/glyphs.js" as G
import "../compose/draft/draft-out.js" as DraftOut

PanePopover {
    id: popover

    property var event: null

    name: "more" // i18n: not text
    align: "right"

    PickMenu {
        rows: popover.event ? [
            {
                "text": qsTrId("calendar.moreMenu.openInBrowser"),
                "glyph": G.openNew,
                "hint": "Google Calendar" // i18n: not text
                ,
                "action": () => CalendarStore.openInBrowser(popover.event.id)
            },
            {
                "text": qsTrId("calendar.moreMenu.copyEventLink"),
                "glyph": G.link,
                "action": () => {
                    Quickshell.clipboardText = popover.event.htmlLink;
                    popover.view.toast(qsTrId("calendar.moreMenu.eventLinkCopied"));
                }
            },
            popover.event.readOnly ? null : {
                "text": qsTrId("calendar.moreMenu.duplicate"),
                "glyph": G.copy,
                "action": () => popover.view.compose("form", DraftOut.duplicate(popover.event))
            }].filter(Boolean) : []
        onDone: popover.close()
    }
}
