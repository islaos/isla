pragma ComponentBehavior: Bound

// The meta line under an event row's title: now, invite, Meet or place or Focus, room, overlap, else the length.
import QtQuick
import qs.services.state
import qs.ui
import "../../core/dates.js" as Dates
import "../kit/glyphs.js" as G
import "../calendar-days.js" as Days

Row {
    id: meta

    required property var event
    required property date now

    // [{ text, glyph, tone: "dim" | "faint" | "accent" | "warn", bold }]
    readonly property var bits: {
        const ev = event;
        const out = [];
        if (now >= ev.start && now < ev.end)
            out.push({
                text: qsTrId("calendar.rowMeta.now"),
                tone: "accent",
                bold: true
            });
        if (ev.invite)
            out.push({
                text: qsTrId("calendar.rowMeta.invite"),
                tone: "accent"
            });
        if (ev.meetUrl)
            out.push({
                glyph: G.videoOutline,
                text: "Meet" // i18n: not text
            });
        else if (ev.location)
            out.push({
                glyph: G.mapMarker,
                text: ev.location.split(",")[0]
            });
        else if (ev.focus)
            out.push({
                glyph: G.target,
                text: qsTrId("calendar.rowMeta.focus")
            });
        if (ev.room)
            out.push({
                text: "·",
                tone: "faint"
            }, {
                text: ev.room.split(",")[0]
            });
        if ((ev.overlaps || []).length > 0)
            out.push({
                text: "·",
                tone: "faint"
            }, {
                text: qsTrId("calendar.rowMeta.overlap"),
                tone: "warn"
            });
        if (!out.length)
            out.push({
                text: Dates.dur(Days.lengthMin(ev))
            });
        return out;
    }

    function toneColor(tone) {
        return tone === "accent" ? Theme.accent : tone === "warn" ? Theme.danger : tone === "faint" ? Theme.inkFaint : Theme.inkDim;
    }

    spacing: 6
    clip: true

    Repeater {
        model: meta.bits

        Row {
            id: bit

            required property var modelData

            // Every bit is one text line tall, so the Row lines them up without
            // an anchor (which reads a null parent while the Repeater drops it).
            height: label.implicitHeight
            spacing: 4

            // The icon font's line box is taller than the text's; the text sets the line.
            Glyph {
                height: parent.height
                visible: !!bit.modelData.glyph
                text: bit.modelData.glyph || ""
                size: 13
                color: Theme.inkDim
            }
            Text {
                id: label

                anchors.verticalCenter: parent.verticalCenter
                text: bit.modelData.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: bit.modelData.bold ? Font.Bold : Font.Normal
                color: meta.toneColor(bit.modelData.tone)
                renderType: Theme.textRendering
            }
        }
    }
}
