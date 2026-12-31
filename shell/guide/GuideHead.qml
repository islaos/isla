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
            return Guide.matched.length === 0 ? qsTrId("guide.guideHead.nothingMatches").arg(Guide.query) : qsTrId("guide.guideHead.nOfFeaturesMatch", Guide.matched.length).arg(total);
        const fresh = Guide.newIds.length;
        const count = qsTrId("guide.guideHead.nFeatureS", total);
        return fresh === 0 ? count : Fill.fill(qsTrId("guide.guideHead.nNewSinceYourLast", fresh), [count]);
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
            text: qsTrId("guide.guideHead.features")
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
