// Demo mode OSD activity: "Demo mode" and on or off, briefly, as it is switched.
import QtQuick
import qs.pill
import qs.services.demo
import qs.services.state
import qs.services.system
import qs.ui

// Switching demo mode (Super+Alt+P, the IPC, Island settings) widens the
// pill for a moment, like the layout OSD: a glyph, "Demo mode" and its
// state. The only sign of it on screen, gone before a recording starts.
Activity {
    id: osd

    required property string screenName

    name: "demo" // i18n: not text
    priority: 40
    wanted: Osd.kind === "demo" && Osd.screen === screenName
    radius: implicitHeight / 2
    implicitWidth: Math.max(220, row.implicitWidth + 32)
    implicitHeight: 40

    Reveal {
        anchors.fill: parent
        shown: osd.shown
        delay: 60
        fromScale: 0.92

        Row {
            id: row

            anchors.centerIn: parent
            spacing: 10

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 17
                color: Theme.ink
                // nf-md-incognito, nf-md-incognito_off
                text: String.fromCodePoint(Demo.active ? 0xF05F9 : 0xF0075)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("osd.demoOsdView.demoMode")
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Demo.active ? qsTrId("osd.demoOsdView.on") : qsTrId("osd.demoOsdView.off")
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Demo.active ? Theme.accent : Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
