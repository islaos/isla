// Keyboard layout OSD activity: the layout code and name, briefly, on a switch.
import QtQuick
import qs.pill
import qs.services.state
import qs.services.system
import qs.ui

// Keyboard layout switch (Super+Space): the pill widens briefly into a
// keyboard glyph, the layout code and its full name, then tucks back in.
Activity {
    id: osd

    required property string screenName

    name: "layout" // i18n: not text
    priority: 40
    wanted: Osd.kind === "layout" && Osd.screen === screenName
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
                // The layout's glyph (the keyboard glyph is a keyboard device).
                text: Theme.glyph.translate
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Osd.layoutCode
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                color: Theme.accent
                renderType: Theme.textRendering
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Osd.layoutName
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
