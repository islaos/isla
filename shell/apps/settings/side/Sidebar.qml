pragma ComponentBehavior: Bound

// The Settings app's sidebar: Close and "Settings", then the sections under their group labels (System, Look, Session, Isla).
import QtQuick
import qs.control.parts
import qs.services.guide
import qs.services.state
import qs.ui.scroll

// HANDOFF "Slice 15": 240 wide (the app sets it), padding 8, radius 16,
// `raised`; the title row is the Close round button and "Settings" 15
// bold; group labels 11 bold `inkDim`, 12 above and 4 below. It fits
// without scrolling at 660; a shorter app (a small monitor) scrolls it.
// Keyboard (the app's HubKeys, section "side"): `focusIndex` 0 is Close,
// then each section in order.
Rectangle {
    id: side

    // [{ title, items: [{ id, title, glyph }] }] (sections.js).
    property var groups: []
    property string current
    property int focusIndex: -1

    readonly property var flat: groups.reduce((all, g) => all.concat(g.items), [])

    signal picked(string id)
    signal closeRequested

    radius: 16
    color: Theme.raised

    Flickable {
        anchors.fill: parent
        anchors.margins: 8
        contentWidth: width
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        clip: interactive

        Column {
            id: column

            width: parent.width

            Item {
                width: parent.width
                height: 40

                RoundButton {
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: Theme.glyph.close
                    label: "Close"
                    focused: side.focusIndex === 0
                    onClicked: side.closeRequested()
                }

                Text {
                    x: 44
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Settings"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(15)
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
            }

            Repeater {
                model: side.groups

                delegate: Column {
                    id: group

                    required property var modelData

                    width: column.width

                    Text {
                        x: 12
                        topPadding: 12
                        bottomPadding: 4
                        text: group.modelData.title
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(11)
                        font.weight: Font.Bold
                        color: Theme.inkDim
                        renderType: Theme.textRendering
                    }

                    Repeater {
                        model: group.modelData.items

                        delegate: SideItem {
                            required property var modelData

                            glyph: Theme.glyph[modelData.glyph] ?? ""
                            title: modelData.title
                            current: modelData.id === side.current
                            marked: modelData.id === "features" && Guide.hasNew
                            focused: side.focusIndex > 0 && side.flat[side.focusIndex - 1]?.id === modelData.id
                            onClicked: side.picked(modelData.id)
                        }
                    }
                }
            }
        }

        EdgeScroll {}
    }
}
