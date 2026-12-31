// The list's head line: the box or category listed (or the search), its unread count, "Updating" while cached rows wait for fresh ones, and Refresh.
import QtQuick
import qs.apps.mail
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G
import "../../store/texts.js" as Texts

Item {
    id: head

    readonly property var current: MailStore.view || {}
    readonly property var box: (MailStore.boxes || []).find(b => b.id === current.box) || null
    readonly property var categoryNames: ({
            primary: qsTrId("mail.listHead.primary"),
            promotions: qsTrId("mail.listHead.promotions"),
            social: qsTrId("mail.listHead.social"),
            updates: qsTrId("mail.listHead.updates"),
            forums: qsTrId("mail.listHead.forums")
        })
    readonly property string title: current.query ? qsTrId("mail.listHead.searchResults") : current.category ? categoryNames[current.category] || current.category : box ? Texts.title(box) : ""
    readonly property int unread: current.query ? 0 : current.category ? (MailStore.categories || {})[current.category] || 0 : box && ["inbox", "spam", "label"].includes(box.role) ? box.unread || 0 : 0
    readonly property bool updating: MailStore.cached || (MailStore.loading && (MailStore.threads || []).length > 0)

    height: 30

    Row {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: head.title
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: head.unread > 0
            text: qsTrId("mail.listHead.nUnread", head.unread)
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Glyph {
            id: spin

            anchors.verticalCenter: parent.verticalCenter
            visible: head.updating
            text: G.sync
            size: 13
            color: Theme.inkFaint

            // Only while it shows: a loop on Qt's timer makes every window draw each frame (docs/qt.md).
            RotationAnimation on rotation {
                running: head.updating && spin.visible && !Theme.reducedMotion
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 1200
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: head.updating
            rightPadding: 4
            text: qsTrId("mail.listHead.updating")
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 28
            quiet: true
            glyph: G.refresh
            glyphSize: 15
            label: qsTrId("mail.listHead.refresh")
            onClicked: MailStore.refresh()
        }
    }
}
