// A monitor that reports only a safe mode (its EDID was lost): the warning mark and what to do, under its row on the Display page and instead of its resolutions in Displays.
import QtQuick
import qs.services.state
import qs.ui

// `mode` is the safe mode it reports ("640x480", Screens' `lost`). No
// resolution can fix it from here: only a re-probe of the connection
// (the monitor off and on, or its cable out and in) brings its modes
// back. The 20 px mark in the 24 px glyph slot, the words at 48 like an
// indented row's, wrapping, 12 above and below.
Item {
    id: hint

    property string mode

    width: parent ? parent.width : 0
    implicitHeight: words.implicitHeight + 24

    Accessible.role: Accessible.StaticText
    Accessible.name: words.text

    Glyph {
        x: 12
        y: 12 + Math.round((Theme.fs(18) - 20) / 2)
        width: 24
        size: 20
        color: Theme.warning
        text: Theme.glyph.alert
    }

    Text {
        id: words

        x: 48
        y: 12
        width: parent.width - 60
        wrapMode: Text.WordWrap
        lineHeight: 1.4
        text: qsTr("This monitor reports only %1. Its connection lost its details: turn the monitor off and on, or reconnect its cable.").arg(hint.mode)
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
