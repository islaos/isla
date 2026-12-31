pragma ComponentBehavior: Bound

// The picker's button row: Previous, Next, Random, then Browse Wallhaven or Browse Workshop; only the ones that work now are available.
import QtQuick
import qs.control.parts
import qs.services.state

Row {
    id: row

    required property var picker

    spacing: 8

    Repeater {
        model: [[qsTrId("wallpaper.pickerButtons.previous"), Theme.glyph.back], [qsTrId("wallpaper.pickerButtons.next"), Theme.glyph.forward], [qsTrId("wallpaper.pickerButtons.random"), Theme.glyph.shuffle], row.picker.workshop ? [qsTrId("wallpaper.pickerButtons.browseWorkshop"), Theme.glyph.steam] : [qsTrId("wallpaper.pickerButtons.browseWallhaven"), Theme.glyph.imageSearch]]

        delegate: PillButton {
            required property var modelData
            required property int index

            small: true
            visible: index < 3 || !row.picker.moving || row.picker.workshop
            text: modelData[0]
            glyph: modelData[1]
            available: row.picker.buttons.includes(index)
            focused: row.picker.focusStop === "button:" + row.picker.buttons.indexOf(index)
            onClicked: row.picker.press(index)
        }
    }
}
