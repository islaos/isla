// The lead of a browser row: track number or art, plus the queue grip on Isla's queue rows.
import QtQuick
import qs.apps.spotify.browse.results.kit
import qs.apps.spotify.browse.results

Item {
    id: lead

    property var row: ({})
    property bool playing: false
    property bool paused: false
    property bool lit: false
    property bool holdArt: false
    property bool inQueue: false
    property bool selected: false

    signal dragMoved(real dy)
    signal dragDropped

    anchors.fill: parent

    RowNumber {
        row: lead.row
        playing: lead.playing
        paused: lead.paused
        lit: lead.lit
    }

    RowArt {
        x: 8
        y: 4
        visible: lead.row.num === undefined
        image: lead.holdArt ? "" : lead.row.image || ""
        mosaic: lead.holdArt ? [] : lead.row.mosaic || []
        round: lead.row.round === true
        glyph: lead.row.glyph || "note"
        seed: lead.row.title || ""
        playing: lead.playing
        paused: lead.paused
    }

    QueueGrip {
        x: 8
        y: 4
        visible: lead.inQueue
        revealed: lead.selected
        onMoved: dy => lead.dragMoved(dy)
        onDropped: lead.dragDropped()
    }
}
