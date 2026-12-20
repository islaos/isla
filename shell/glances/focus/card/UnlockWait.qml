// The Unlock wait in the Focus card: the line of the moment, crossfading to the next every 6 s, over a bar that fills in 60 s.
import QtQuick
import qs.glances.parts
import qs.services.focus
import qs.services.state

// The line is 15 px, wrapping, at least two lines tall so the card keeps
// its height when a short one follows a long one. The bar is 4 tall,
// radius 2, `fill` with the accent growing over it, one step a second.
Column {
    id: wait

    width: parent ? parent.width : 0
    spacing: 14
    topPadding: 4
    bottomPadding: 4

    Item {
        x: 4
        width: parent.width - 8
        height: Math.max(says.implicitHeight, Math.ceil(2 * 1.35 * says.font.pixelSize))

        Label {
            id: says

            property string shownLine: FocusUnlock.line

            width: parent.width
            size: 15
            wrapMode: Text.Wrap
            lineHeight: 1.35
            textFormat: Text.PlainText
            text: shownLine

            // Out, the next line in, then back up.
            SequentialAnimation on opacity {
                id: swap

                running: false

                NumberAnimation {
                    to: 0
                    duration: Theme.reducedMotion ? 0 : 160
                    easing.type: Easing.OutCubic
                }
                ScriptAction {
                    script: says.shownLine = FocusUnlock.line
                }
                NumberAnimation {
                    to: 1
                    duration: Theme.reducedMotion ? 0 : 320
                    easing.type: Easing.OutCubic
                }
            }

            Connections {
                target: FocusUnlock

                function onLineChanged() {
                    swap.restart();
                }
            }
        }
    }

    Rectangle {
        x: 4
        width: parent.width - 8
        height: 4
        radius: 2
        color: Theme.fill

        Rectangle {
            width: parent.width * FocusUnlock.progress
            height: parent.height
            radius: 2
            color: Theme.accent

            Behavior on width {
                NumberAnimation {
                    duration: Theme.reducedMotion ? 0 : 1000
                    easing.type: Easing.Linear
                }
            }
        }
    }
}
