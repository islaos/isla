pragma ComponentBehavior: Bound

// A row of 96 px cards (Home: Jump back in, your artists): cover, bold title and a dim line under it.
import QtQuick
import QtQuick.Effects
import qs.services.state
import qs.ui.motion
import qs.apps.spotify.browse.results.row
import "../../service/rows/words.js" as Words

// 150 tall; cards 96 wide, 12 apart, from x 8. The pointer lifts a card's
// cover 2 px with a shadow. A click hands the card to `picked`.
Item {
    id: cards

    property var items: []

    signal picked(var card)

    height: 150

    Row {
        x: 8
        y: 4
        spacing: 12

        Repeater {
            model: cards.items

            delegate: Item {
                id: card

                required property var modelData

                readonly property bool hovered: mouse.hot

                width: 96
                height: 140
                Accessible.role: Accessible.Button
                Accessible.name: Words.of(modelData, "title") // i18n: not text

                RectangularShadow {
                    anchors.fill: cover
                    radius: cover.radius
                    blur: 18
                    offset.y: 8
                    color: Theme.shadow
                    opacity: card.hovered ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                RowArt {
                    id: cover

                    y: card.hovered ? -2 : 0
                    size: 96
                    image: card.modelData.image || ""
                    mosaic: card.modelData.mosaic || []
                    round: card.modelData.round === true
                    glyph: card.modelData.glyph || "note"
                    seed: card.modelData.title || ""

                    Behavior on y {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Column {
                    y: 104
                    width: parent.width
                    spacing: 2

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: Words.of(card.modelData, "title") // i18n: not text
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(13)
                        font.weight: Font.Bold
                        height: 16
                        verticalAlignment: Text.AlignVCenter
                        color: Theme.ink
                        renderType: Theme.textRendering
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: Words.of(card.modelData, "subtitle") // i18n: not text
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        height: 14
                        verticalAlignment: Text.AlignVCenter
                        color: Theme.inkDim
                        renderType: Theme.textRendering
                    }
                }

                MotionArea {
                    id: mouse

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: cards.picked(card.modelData)
                }
            }
        }
    }
}
