// The Focus bubble: the target glyph and until when, the pause left or Off.
import QtQuick

Item {
    implicitWidth: line.implicitWidth
    implicitHeight: 32

    FocusLine {
        id: line

        anchors.centerIn: parent
        spacing: 6
    }
}
