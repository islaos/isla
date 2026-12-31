// The jump field's live preview: where it goes ("Friday, October 9", "in 3 days · 2 events", Enter), a hint, or "Couldn't read that date".
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import qs.services.system
import qs.ui
import "jump-parse.js" as Parse
import "../calendar-days.js" as Days
import "../kit/glyphs.js" as G

Item {
    id: preview

    required property string query
    required property var target
    required property int count

    implicitHeight: 34

    Text {
        x: 4
        width: parent.width - 8
        anchors.verticalCenter: parent.verticalCenter
        visible: !preview.target
        wrapMode: Text.WordWrap
        text: preview.query.trim() !== "" ? qsTrId("calendar.jumpPreview.couldntReadThatDate") : Parse.hint()
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: preview.query.trim() !== "" ? Theme.danger : Theme.inkFaint
        renderType: Theme.textRendering
    }

    Item {
        anchors.fill: parent
        visible: !!preview.target

        Glyph {
            x: 4
            width: 18
            anchors.verticalCenter: parent.verticalCenter
            text: G.arrowRight
            size: 15
            color: Theme.accent
        }
        Column {
            x: 30
            width: parent.width - x - enterCap.width - 12
            anchors.verticalCenter: parent.verticalCenter

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: preview.target ? Days.dateLong(preview.target.date, Clock.now) : ""
                font.family: Theme.font
                font.pointSize: Theme.pt(13.5)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: preview.target ? preview.target.how + " · " + (preview.count ? qsTrId("calendar.jumpPreview.nEventS", preview.count) : qsTrId("calendar.jumpPreview.free")) : ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
        KeyCap {
            id: enterCap

            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            key: "Enter" // i18n: not text
        }
    }
}
