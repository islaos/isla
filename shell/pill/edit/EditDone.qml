// Edit mode's accent Done button: a check and the word, 36 px, applying the new order.
import QtQuick
import qs.services.state
import qs.ui

// The mock's .f-done: 36 px, radius 18, padding 0 14 0 11, gap 6, the
// accent fill with its ink, 13 bold.
Rectangle {
    id: done

    signal clicked

    width: 11 + glyph.implicitWidth + 6 + label.implicitWidth + 14
    height: 36
    radius: 18
    color: area.containsMouse ? Theme.mix(Theme.accent, Theme.inkOnAccent, 0.12) : Theme.accent

    Glyph {
        id: glyph

        x: 11
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        text: Theme.glyph.check
        color: Theme.inkOnAccent
    }

    Text {
        id: label

        x: 11 + glyph.implicitWidth + 6
        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("pill.editDone.done")
        color: Theme.inkOnAccent
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.bold: true
        renderType: Theme.textRendering
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        onClicked: done.clicked()
    }
}
