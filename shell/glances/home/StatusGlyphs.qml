// Home's status glyphs: network, volume (the wheel over it steps the volume), Bluetooth, and in the full rest pill the tray, Do not disturb and the muted microphone.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

// `full`: today's compact pill (14 px glyphs 7 apart, the tray and the
// DND bell too). Otherwise the expanded module (15 px, 6 apart). The wheel
// over the volume glyph changes the volume instead of paging (gestures
// SPEC 4.2).
Row {
    id: status

    property bool full: false

    readonly property int size: full ? 14 : 15

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    spacing: full ? 7 : 6

    Glyph {
        size: status.size
        color: SystemStatus.online ? Theme.inkDim : Theme.danger
        text: SystemStatus.networkGlyph
    }
    Glyph {
        size: status.size
        color: Theme.inkDim
        text: SystemStatus.volumeGlyph

        VolumeWheel {
            margin: 8
        }
    }
    Glyph {
        size: status.size
        visible: SystemStatus.bluetoothOn
        color: SystemStatus.bluetoothDevice ? Theme.accent : Theme.inkDim
        text: SystemStatus.bluetoothGlyph
    }
    Glyph {
        size: 13
        visible: status.full && SystemStatus.trayItems.length > 0
        color: SystemStatus.trayNeedsAttention ? Theme.accent : Theme.inkFaint
        text: Theme.glyph.tray
    }
    Glyph {
        size: 13
        visible: status.full && IslaState.dnd
        color: Theme.inkDim
        text: Theme.glyph.bellOff
    }
    Glyph {
        size: 13
        visible: status.full && SystemStatus.micMuted
        color: Theme.danger
        text: Theme.glyph.microphoneOff
    }
}
