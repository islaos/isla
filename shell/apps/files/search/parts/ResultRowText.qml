// The text of a Find result row: the highlighted name with its detail, or the name over the place and edit date.
import QtQuick
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

Column {
    id: col

    required property var hit
    required property bool best
    required property bool lit
    // The name and the detail as styled text, the place line of the best hit.
    required property string nameHtml
    required property string detailHtml
    required property string placeText

    spacing: 2
    // Demo mode: the name, the place and a content hit's line.
    layer.enabled: col.hit !== null && !Demo.reveals(col.hit.path)
    layer.effect: DemoBlur {}

    Row {
        width: parent.width
        spacing: 10

        Text {
            id: name

            width: Math.min(implicitWidth, parent.width * (col.hit && col.hit.lineNo !== undefined ? 0.45 : 0.62))
            text: col.nameHtml
            textFormat: Text.StyledText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width - name.width - 10
            anchors.baseline: name.baseline
            visible: !col.best
            text: col.detailHtml
            textFormat: Text.StyledText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: col.lit ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
        }
    }
    Text {
        visible: col.best
        width: parent.width
        text: col.placeText
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: col.lit ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }
}
