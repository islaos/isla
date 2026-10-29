// The app's frame: boxes, the list and, while a conversation is open, the reader sliding in as the boxes fold to a rail; the foot under them.
import QtQuick
import qs.apps.mail.view.boxes
import qs.apps.mail.view.list
import qs.apps.mail.view.reader
import qs.services.state
import qs.ui

Reveal {
    id: frame

    required property MailState mail
    required property string screenName
    property bool goPending: false
    readonly property bool reading: mail.reading
    readonly property int motion: Theme.reducedMotion ? 0 : 320
    // Widths while reading: the rail, the narrow list; the reader takes the rest.
    readonly property real railWidth: 52
    readonly property real listNarrow: 330
    readonly property real readerWidth: width - railWidth - listNarrow - 16
    readonly property alias reader: reader

    delay: 60
    inDuration: 340
    fromScale: 0.97
    transformOrigin: Item.Top

    Item {
        id: body

        width: parent.width
        anchors.top: parent.top
        anchors.bottom: foot.top

        BoxPane {
            id: boxes

            width: frame.reading ? frame.railWidth : 196
            height: parent.height
            mail: frame.mail
            screenName: frame.screenName
            rail: frame.reading

            Behavior on width {
                NumberAnimation {
                    duration: frame.motion
                    easing.type: Easing.OutCubic
                }
            }
        }

        ListPane {
            x: boxes.width + 8
            width: (frame.reading ? frame.listNarrow : body.width - x)
            height: parent.height
            mail: frame.mail
            wide: width > 560

            Behavior on width {
                NumberAnimation {
                    duration: frame.motion
                    easing.type: Easing.OutCubic
                }
            }
        }

        // The reader's surface: Theme.sheet with a line on its left, like the calendar's detail pane.
        Rectangle {
            id: surface

            x: frame.reading ? body.width - frame.readerWidth : body.width + 12
            width: frame.readerWidth
            height: parent.height
            color: Theme.sheet
            visible: frame.reading || x < body.width

            Rectangle {
                width: 1
                height: parent.height
                color: Theme.line
            }

            Behavior on x {
                NumberAnimation {
                    duration: frame.motion
                    easing.type: Easing.OutCubic
                }
            }

            Reader {
                id: reader

                anchors.fill: parent
                anchors.topMargin: 6
                anchors.bottomMargin: 10
                mail: frame.mail
                onNoticed: text => frame.mail.noticed(text)
            }
        }
    }

    MailFoot {
        id: foot

        anchors.bottom: parent.bottom
        width: parent.width
        mail: frame.mail
        goPending: frame.goPending
    }
}
