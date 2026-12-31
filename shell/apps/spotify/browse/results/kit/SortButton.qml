// A list's sort control: a quiet text button saying the sort ("Recently added", "Your order", "A to Z"), or the A to Z progress.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion
import "../../../../../services/i18n/fill.js" as Fill
import "../../../../../services/i18n/locale.js" as Lang

// 24 tall, radius 12, padding 0 8, gap 4: the sort glyph (14) and the
// label at fs(12) in inkDim; under the pointer a `fillHover` overlay, ink
// in ink. While A to Z fetches the whole list it says "Sorting, 1,250 of
// 5,000" (tabular digits) and does nothing on click.
Item {
    id: button

    property string label: ""
    // Items in and the total while A to Z loads; loaded < 0 otherwise.
    property int loaded: -1
    property int total: 0
    readonly property bool sorting: loaded >= 0

    signal clicked

    function number(n) {
        return Number(n).toLocaleString(Lang.chosen(), "f", 0);
    }

    width: Math.ceil(content.implicitWidth) + 16
    height: 24

    HoverFill {
        radius: 12
        color: Theme.fillHover
        on: area.containsMouse && !button.sorting
    }

    Row {
        id: content

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: !button.sorting
            size: 14
            text: Theme.glyph.sort
            color: area.containsMouse ? Theme.ink : Theme.inkDim
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.sorting ? Fill.fill(qsTrId("spotify.sortButton.sortingOf"), [button.number(button.loaded), button.number(button.total)]) : button.label
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: area.containsMouse && !button.sorting ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: button.sorting ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: if (!button.sorting)
            button.clicked()
    }
}
