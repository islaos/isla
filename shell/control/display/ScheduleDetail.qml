// What night light's schedule means, under its choice: Manual's note, the sunset and sunrise with the place, or Custom's From and To fields.
import QtQuick
import qs.services.display
import qs.services.state
import qs.ui

// HANDOFF "Slice 5": hints 12 px dim, 12 in from the sides with 12 below;
// the sunset hint leads with `weatherSunset`. Its "Change location" link
// waits for the Settings app's Location (slice 15). Custom's fields sit
// in a row 16 apart. edit(i) and step(i, dir) are the hub keys' Enter and
// Left or Right on field `i` (0 From, 1 To).
Item {
    id: detail

    required property var view
    // The focused field, 0 or 1; anything else for none.
    property int focusIndex: -1

    readonly property string mode: NightLight.schedule
    readonly property var night: NightLight.night

    function edit(i) {
        (i === 0 ? from : to).edit();
    }

    function step(i, dir) {
        (i === 0 ? from : to).step(dir);
    }

    function hm(ms) {
        return Qt.formatTime(new Date(ms), "HH:mm");
    }

    width: parent ? parent.width : 0
    implicitHeight: mode === "custom" ? fields.height + 16 : hint.implicitHeight + 16

    Row {
        id: hint

        x: 12
        y: 4
        width: detail.width - 24
        spacing: 6
        visible: detail.mode !== "custom"

        Glyph {
            id: sunset

            visible: detail.mode === "sun"
            size: 14
            color: Theme.inkDim
            text: Theme.glyph.weatherSunset
        }
        Text {
            width: hint.width - (sunset.visible ? sunset.width + hint.spacing : 0)
            wrapMode: Text.WordWrap
            lineHeight: 1.3
            text: detail.mode === "manual" ? "Stays as you set it until you turn it off." : !NightLight.hasPlace ? "Sunset to sunrise needs your location, which is not known yet." : detail.night ? "Sunset " + detail.hm(detail.night[0]) + ", sunrise " + detail.hm(detail.night[1]) + (NightLight.place !== "" ? " in " + NightLight.place : "") + ", eased over 30 min." : "The sun does not set or rise here today."
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: fields

        x: 12
        y: 4
        spacing: 16
        visible: detail.mode === "custom"

        TimeField {
            id: from

            label: "From"
            value: NightLight.from
            focused: detail.focusIndex === 0
            onPicked: hm => NightLight.setTime("from", hm)
            onDone: detail.view.keys.forceActiveFocus()
        }
        TimeField {
            id: to

            label: "To"
            value: NightLight.to
            focused: detail.focusIndex === 1
            onPicked: hm => NightLight.setTime("to", hm)
            onDone: detail.view.keys.forceActiveFocus()
        }
    }
}
