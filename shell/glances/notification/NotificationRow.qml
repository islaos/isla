// A new notification in the pill: the sender's picture, the summary and app, one line of body, and the ring of its 5 s.
import QtQuick
import qs.notifications
import qs.services.state
import qs.ui

// SPEC 5 Notificação: 56 / 26, padding 0 16 0 10, gap 12; the picture 36
// (the sender's face with the app's mark, as the banner draws it), the
// summary 14 bold with the app 11.5 faint beside it, the body 12 dim on one
// line (at most 300 wide), "agora" 12 faint, then the 18 px ring in the
// app's tone emptying over the dwell.
TempRow {
    id: row

    readonly property var n: entry && entry.data ? entry.data.n : null
    readonly property string app: n ? (n.appName || "") : ""

    // The ring takes the app's colour, as the mock's tiles do.
    function toneFor(desktopEntry) {
        if (/whatsapp/i.test(desktopEntry))
            return "#25d366";
        if (/slack/i.test(desktopEntry))
            return "#ecb22e";
        return Theme.accent;
    }

    implicitWidth: 10 + line.implicitWidth + 16

    Row {
        id: line

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            height: 36

            Artwork {
                id: picture

                size: 36
                icon: !NotificationCenter.hasPicture(row.n)
                fallback: Theme.glyph.bell
                source: NotificationCenter.iconFor(row.n)
            }

            AppMark {
                source: NotificationCenter.markFor(row.n)
                x: picture.width - width + 4
                y: picture.height - height + 4
                scale: 0.8
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Row {
                spacing: 6

                Text {
                    id: summary

                    width: Math.min(implicitWidth, 300)
                    elide: Text.ElideRight
                    text: row.n ? (row.n.summary || row.app) : ""
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }

                Text {
                    id: appName

                    anchors.verticalCenter: summary.verticalCenter
                    visible: row.n !== null && row.n.summary !== "" && row.app !== ""
                    text: row.app
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: 11
                    color: Theme.inkFaint
                    renderType: Text.NativeRendering
                }
            }

            Text {
                visible: text !== ""
                width: Math.min(implicitWidth, 300)
                elide: Text.ElideRight
                maximumLineCount: 1
                text: row.n ? row.n.body.replace(/\s*\n\s*/g, " ") : ""
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 4
            text: "agora"
            font.family: Theme.font
            font.pixelSize: 12
            color: Theme.inkFaint
            renderType: Text.NativeRendering
        }

        LifeRing {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.temps !== null && row.temps.dwellOf(row.entry ?? {}) > 0
            value: row.remaining
            color: row.toneFor(row.n ? row.n.desktopEntry : "")
        }
    }
}
