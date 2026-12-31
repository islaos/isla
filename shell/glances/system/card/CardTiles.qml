// The System card's tiles: CPU, GPU, Memory and Disks two by two, or CPU, Memory and Disks in a row when there is no GPU.
import QtQuick
import qs.glances.system.parts
import qs.services.sampler
import qs.services.state
import "../format.js" as Format

// HANDOFF slice 6: 8 apart; each graph is 40 tall over 40 samples, a
// 1.6 px accent line over the accent at 16%. CPU and GPU scale to their
// recent peak (never under 25%, a quiet machine stays a low line);
// memory to the whole of it. Each row is as tall as its tallest tile (the
// concept's grid): the second, with the disks' two bars, 132.
Item {
    id: tiles

    readonly property bool three: !Sampler.gpu
    readonly property real tileWidth: three ? (width - 16) / 3 : (width - 8) / 2
    readonly property real firstRow: three ? Math.max(cpu.implicitHeight, memory.implicitHeight, disks.implicitHeight) : Math.max(cpu.implicitHeight, gpu.implicitHeight)
    readonly property real secondRow: Math.max(memory.implicitHeight, disks.implicitHeight)

    implicitHeight: three ? firstRow : firstRow + 8 + secondRow

    TileFrame {
        id: cpu

        width: tiles.tileWidth
        height: tiles.firstRow
        compact: tiles.three
        glyph: Theme.glyph.cpu
        name: "CPU" // i18n: not text
        value: Format.percent(Sampler.cpu?.usage)
        caption: Format.cpuCaption(Sampler.cpu)
        loading: Sampler.cpu === null

        Graph {
            history: Sampler.cpuHistory
            ceiling: Format.ceiling(Sampler.cpuHistory.peak, 25, 100)
        }
    }

    TileFrame {
        id: gpu

        x: tiles.tileWidth + 8
        width: tiles.tileWidth
        height: tiles.firstRow
        visible: !tiles.three
        glyph: Theme.glyph.gpu
        name: "GPU" // i18n: not text
        value: Format.percent(Sampler.gpuNow?.usage)
        caption: Format.gpuCaption(Sampler.gpuName, Sampler.gpuNow)
        loading: Sampler.gpuNow === null

        Graph {
            history: Sampler.gpuHistory
            ceiling: Format.ceiling(Sampler.gpuHistory.peak, 25, 100)
        }
    }

    TileFrame {
        id: memory

        x: tiles.three ? tiles.tileWidth + 8 : 0
        y: tiles.three ? 0 : tiles.firstRow + 8
        width: tiles.tileWidth
        height: tiles.three ? tiles.firstRow : tiles.secondRow
        compact: tiles.three
        glyph: Theme.glyph.memory
        name: qsTrId("glances.cardTiles.memory")
        value: Format.size(Sampler.memory?.used)
        valueChars: 7.5
        caption: Format.memoryCaption(Sampler.memory)
        loading: Sampler.memory === null

        Graph {
            history: Sampler.memoryHistory
            ceiling: 100
        }
    }

    TileFrame {
        id: disks

        x: tiles.three ? 2 * (tiles.tileWidth + 8) : tiles.tileWidth + 8
        y: tiles.three ? 0 : tiles.firstRow + 8
        width: tiles.tileWidth
        height: tiles.three ? tiles.firstRow : tiles.secondRow
        compact: tiles.three
        glyph: Theme.glyph.harddisk
        name: qsTrId("glances.cardTiles.disks")
        value: Sampler.disks && Sampler.disks.length > 0 ? Format.percent(100 * Sampler.disks[0].used / Sampler.disks[0].total) : ""
        loading: Sampler.disks === null
        captioned: false
        bodyHeight: bars.implicitHeight

        DiskBars {
            id: bars

            width: parent.width
            visible: !disks.loading
            disks: Sampler.disks ?? []
        }
    }

    component Graph: GraphSlot {
        anchors.fill: parent
        count: 40
        lineColor: Theme.accent
        fillColor: Qt.alpha(Theme.accent, 0.16)
    }
}
