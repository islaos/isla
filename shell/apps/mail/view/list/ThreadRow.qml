// One conversation in the list: unread dot, senders with the count, subject, snippet, attachment mark, date and star; one line when the list is wide, three beside the reader.
import QtQuick
import qs.apps.mail
import qs.services.state
import qs.ui
import qs.ui.motion
import "../mail-format.js" as F
import "../kit/glyphs.js" as G

Rectangle {
    id: row

    required property var thread
    required property date now
    property bool cursor: false
    property bool open: false
    property bool wide: false
    readonly property var t: thread
    readonly property bool unread: !!t.unread

    signal clicked

    height: wide ? 44 : 76
    radius: 14
    color: open ? Theme.accentTint : cursor ? Theme.fillHover : mouse.hot ? Theme.fill : Qt.alpha(Theme.fill, 0)

    Accessible.role: Accessible.ListItem
    Accessible.name: (unread ? "Unread, " : "") + F.people(t.people) + ", " + t.subject + ", " + F.listDate(t.date, now)

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }

    Rectangle {
        x: 6
        y: row.wide ? (row.height - height) / 2 : 17
        width: 6
        height: 6
        radius: 3
        color: Theme.accent
        visible: row.unread
    }

    // The senders, then the conversation's message count, faint.
    Row {
        id: who

        x: 18
        y: row.wide ? (row.height - height) / 2 : 9
        width: row.wide ? 170 : row.width - x - right.width - 16
        spacing: 5

        Text {
            id: names

            width: Math.min(implicitWidth, who.width - (count.visible ? count.implicitWidth + who.spacing : 0))
            text: F.people(row.t.people)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13.5)
            font.weight: row.unread ? Font.Bold : Font.Normal
            color: row.unread ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
        }
        Text {
            id: count

            anchors.baseline: names.baseline
            visible: row.t.count > 1
            text: String(row.t.count)
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    // Subject and snippet: one line after the senders when wide, two lines under them when narrow.
    Text {
        id: subject

        x: row.wide ? who.x + who.width + 14 : 18
        y: row.wide ? who.y : 30
        width: row.wide ? Math.min(Math.ceil(subjectWidth.advanceWidth) + 2, row.width - x - right.width - 24) : row.width - x - star.width - 16
        text: row.t.subject || "(no subject)"
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: row.unread ? Font.Bold : Font.Normal
        color: row.unread ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }
    // The subject's full width (the wide row's snippet starts after it).
    TextMetrics {
        id: subjectWidth

        font: subject.font
        text: subject.text
    }
    Text {
        x: row.wide ? subject.x + subject.width + 10 : 18
        y: row.wide ? who.y : 50
        width: row.wide ? Math.max(0, row.width - x - right.width - 20) : row.width - x - 16
        visible: width > 30
        text: row.t.snippet || ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12.5)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    Row {
        id: right

        anchors.right: parent.right
        anchors.rightMargin: row.wide ? 8 : 12
        y: row.wide ? (row.height - height) / 2 : 9
        height: 20
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: !!row.t.attachments
            text: G.paperclip
            size: 14
            color: Theme.inkFaint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: F.listDate(row.t.date, row.now)
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: row.unread ? Font.Bold : Font.Normal
            font.features: {
                "tnum": 1
            }
            color: row.unread ? Theme.ink : Theme.inkFaint
            renderType: Theme.textRendering
        }
        StarButton {
            thread: row.t
            visible: row.wide
        }
    }

    StarButton {
        id: star

        anchors.right: parent.right
        anchors.rightMargin: 6
        y: 26
        thread: row.t
        visible: !row.wide
    }

    component StarButton: CircleButton {
        id: starButton

        property var thread: ({})
        readonly property bool starred: !!thread.starred

        diameter: 28
        dim: !starred
        lit: starred
        glyph: starred ? G.star : G.starOutline
        glyphSize: 15
        label: starred ? "Remove star" : "Add star"
        onClicked: MailStore.act(starButton.starred ? "unstar" : "star", [starButton.thread.id])
    }
}
