// The screen tools' result as a short temporary glance ("toolnote"): a picked color with rgb and hsl to copy, or the lines of text copied from a region.
import QtQuick
import qs.glances.kit
import qs.services.clipboard
import qs.services.state

// ToolNotes (services/tools) pushes { key: "tool:<n>", id: "toolnote",
// kind: "temp", data, dwell } on the focused island: a color stays 5 s,
// text 3 s. A click on a color opens its quick actions, Copy rgb and Copy
// hsl (a right click too; glanceOpen focuses the first); a click on text
// dismisses it, and text has no actions, so no menu.
GlanceDef {
    name: "toolnote" // i18n: not text
    label: qsTrId("glances.toolGlance.screenTool")
    glyph: Theme.glyph.eyedropper
    bubbleable: false
    hideable: false
    available: false
    row: Component {
        ToolRow {}
    }

    function color(entry) {
        const d = entry && entry.data ? entry.data : null;
        return d && d.kind === "color" && !d.failed ? d : null;
    }

    function menuHead(entry) {
        const c = color(entry);
        return {
            glyph: c ? Theme.glyph.eyedropper : Theme.glyph.textRecognition,
            text: "",
            bold: c ? c.hex : label
        };
    }

    function actions(entry) {
        const c = color(entry);
        if (!c)
            return [];
        return [
            {
                label: qsTrId("glances.toolGlance.copy").arg(c.rgb),
                glyph: Theme.glyph.copy,
                run: () => Clipboard.copyText(c.rgb)
            },
            {
                label: qsTrId("glances.toolGlance.copy").arg(c.hsl),
                glyph: Theme.glyph.copy,
                run: () => Clipboard.copyText(c.hsl)
            }
        ];
    }

    function activate(deck, entry, how) {
        if (color(entry))
            deck.menu.show(entry.key, "pill", how === "key" ? "key" : "pointer");
        else
            deck.temps.dismiss(entry.key);
        return true;
    }
}
