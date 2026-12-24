// The Features map's head: the compass in its accent tile, "Features" and how many there are (which are new, or how many a search matches), and the search field on the right.
import QtQuick
import qs.services.guide
import qs.services.state
import qs.ui
import "../services/guide/features.js" as Registry
import "../services/i18n/fill.js" as Fill

Item {
    id: head

    property bool up: false
    property var places: ({})

    readonly property int total: Registry.all(IslaState.featureView).length
    readonly property string line: {
        if (Guide.query !== "")
            return Guide.matched.length === 0 ? qsTr("Nothing matches \u201c%1\u201d.").arg(Guide.query) : qsTr("%n of %1 features match", "", Guide.matched.length).arg(total);
        const fresh = Guide.newIds.length;
        const count = qsTr("%n feature(s)", "", total);
        return fresh === 0 ? count : Fill.fill(qsTr("%1, %n new since your last look", "", fresh), [count]);
    }

    implicitHeight: 40

    Rectangle {
        id: tile

        x: 4
        width: 40
        height: 40
        radius: 20
        color: Theme.accentTint

        Glyph {
            anchors.centerIn: parent
            size: 20
            text: Theme.glyph.compassOutline
            color: Theme.accent
        }
    }

    Column {
        x: tile.x + tile.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: field.x - 16 - x
        spacing: 4

        Text {
            width: parent.width
            text: qsTr("Features")
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }

        Text {
            width: parent.width
            text: head.line
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    GuideField {
        id: field

        x: head.width - width
        up: head.up
        places: head.places
    }
}
