// A new notification in the pill: the sender's picture, the summary and app, one line of body, and the ring of its 5 s.
import QtQuick
import qs.notifications
import qs.notifications.notice
import qs.services.state
import qs.ui

// SPEC 5 Notification, at 100% notification size (every metric here is
// multiplied by k, Theme.notice): 56 / 26, padding 0 16 0 10, gap 12; the
// picture 36 (the sender's face with the app's mark, as the banner draws
// it), the summary 14 bold with the app 11 faint beside it, the body 12 dim
// on one line (at most 300 wide), "now" 12 faint, then the 18 px ring in
// the app's tone emptying over the dwell.
TempRow {
    id: row

    readonly property var n: entry && entry.data ? entry.data.n : null
    readonly property string app: n ? (n.appName || "") : ""
    readonly property string who: NotificationCenter.summaryOf(n)
    readonly property real k: Theme.notice
    readonly property int faceSize: Math.round(36 * k)
    readonly property int maxText: Math.round(300 * k)

    // The ring takes the app's colour, as the mock's tiles do: the web
    // apps' brand colors are identity, only the arc uses them.
    readonly property var tones: [[/whatsapp/i, "#25d366"], [/slack/i, "#ecb22e"], [/discord/i, "#5865f2"], [/telegram/i, "#2aabee"]]

    function toneFor(desktopEntry) {
        const tone = tones.find(([pattern]) => pattern.test(desktopEntry));
        return tone ? tone[1] : Theme.accent;
    }

    implicitHeight: Math.round(56 * k)
    radius: Math.round(26 * k)
    implicitWidth: line.x + line.implicitWidth + Math.round(16 * k)

    Row {
        id: line

        x: Math.round(10 * row.k)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(12 * row.k)

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: row.faceSize
            height: row.faceSize

            Artwork {
                id: picture

                size: row.faceSize
                icon: !NoticePicture.hasPicture(row.n)
                fallback: Theme.glyph.bell
                source: NoticePicture.iconFor(row.n)
            }

            AppMark {
                k: row.k
                source: NoticePicture.markFor(row.n)
                x: picture.width - width + Math.round(4 * row.k)
                y: picture.height - height + Math.round(4 * row.k)
                scale: 0.8
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(row.k)

            Row {
                spacing: Math.round(6 * row.k)

                Text {
                    id: summary

                    width: Math.min(implicitWidth, row.maxText)
                    elide: Text.ElideRight
                    text: row.who
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(14 * row.k)
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }

                Text {
                    id: appName

                    anchors.verticalCenter: summary.verticalCenter
                    visible: row.who !== row.app && row.app !== ""
                    text: row.app
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11 * row.k)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }

            Text {
                visible: text !== ""
                width: Math.min(implicitWidth, row.maxText)
                elide: Text.ElideRight
                maximumLineCount: 1
                text: NotificationCenter.bodyOf(row.n).replace(/\s*\n\s*/g, " ")
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(12 * row.k)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: Math.round(4 * row.k)
            text: qsTrId("glances.notificationRow.now")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12 * row.k)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }

        LifeRing {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.temps !== null && row.temps.dwellOf(row.entry ?? {}) > 0
            size: Math.round(18 * row.k)
            stroke: 2.5 * row.k
            value: row.remaining
            drainMs: row.drainMs
            color: row.toneFor(row.n ? row.n.desktopEntry : "")
        }
    }
}
