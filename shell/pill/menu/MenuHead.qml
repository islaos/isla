// The quick actions card's head line: a 13 px glyph, then the glance's words dim with one bold part in ink.
import QtQuick
import qs.services.state
import qs.ui

// `head` is { glyph, text, bold, tail } (GlanceDef.menuHead, or the def's
// glyph and label): 12 px, text and tail ink dim, bold in ink, tabular
// figures, glyph 6 px before the words (the mock's .f-qa-head).
Row {
    id: line

    property var head: ({})

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        text: line.head.glyph ?? ""
        color: Theme.inkDim
        visible: text !== ""
    }

    Item {
        width: 6
        height: 1
        visible: (line.head.glyph ?? "") !== ""
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.StyledText
        text: line.markup(line.head)
        color: Theme.inkDim
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        renderType: Theme.textRendering
    }

    function esc(s) {
        return String(s ?? "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/ /g, "&nbsp;");
    }

    function markup(h) {
        const bold = h.bold ? "<b><font color=\"" + Theme.ink + "\">" + esc(h.bold) + "</font></b>" : ""; // i18n: not text
        return esc(h.text) + bold + esc(h.tail);
    }
}
