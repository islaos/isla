pragma ComponentBehavior: Bound

// What night light's schedule means, under its choice: Manual's note, the sunset and sunrise with the place, or Custom's From and To fields.
import QtQuick
import qs.control.parts
import qs.services.display
import qs.services.state
import qs.ui

// HANDOFF "Slice 5": hints 12 px dim, 12 in from the sides with 12 below;
// the sunset hint leads with `weatherSunset` and ends in a "Change
// location" link (accent) into the Settings app's Location, a keyboard
// stop of its own (focusIndex 0, openLocation()). Custom's fields sit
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

    function openLocation() {
        view.openSettings("location");
    }

    function hm(ms) {
        return Qt.formatTime(new Date(ms), "HH:mm"); // i18n: not text
    }

    function escaped(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    // The hint, as styled text: the sunset one ends in the link.
    readonly property string hintText: {
        if (mode === "manual")
            return qsTrId("control.scheduleDetail.staysAsYouSetIt");
        const link = " <a href=\"location\">" + qsTrId("control.scheduleDetail.changeLocation") + "</a>"; // i18n: not text
        if (!NightLight.hasPlace)
            return qsTrId("control.scheduleDetail.sunsetToSunriseNeedsYour") + link;
        if (!night)
            return qsTrId("control.scheduleDetail.theSunDoesNotSet") + link;
        const times = NightLight.place !== "" ? qsTrId("control.scheduleDetail.sunsetSunriseInEasedOver") : qsTrId("control.scheduleDetail.sunsetSunriseEasedOver30");
        const hint = times.arg(hm(night[0])).arg(hm(night[1]));
        return (NightLight.place !== "" ? hint.arg(escaped(NightLight.place)) : hint) + link;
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
            id: hintLine

            width: hint.width - (sunset.visible ? sunset.width + hint.spacing : 0)
            wrapMode: Text.WordWrap
            lineHeight: 1.3
            text: detail.hintText
            // Styled only where the link shows (Sunset to sunrise).
            textFormat: detail.mode === "sun" ? Text.StyledText : Text.PlainText
            linkColor: Theme.accent
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
            onLinkActivated: detail.openLocation()

            // The link's cursor and keyboard ring exist only where the
            // link does (Sunset to sunrise).
            Loader {
                anchors.fill: parent
                active: detail.mode === "sun"

                sourceComponent: Item {
                    HoverHandler {
                        cursorShape: hintLine.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                    }

                    Ring {
                        shown: detail.focusIndex === 0
                        cornerRadius: 6
                    }
                }
            }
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

            label: qsTrId("control.scheduleDetail.from")
            value: NightLight.from
            focused: detail.focusIndex === 0
            onPicked: hm => NightLight.setTime("from", hm)
            onDone: detail.view.keys.forceActiveFocus()
        }
        TimeField {
            id: to

            label: qsTrId("control.scheduleDetail.to")
            value: NightLight.to
            focused: detail.focusIndex === 1
            onPicked: hm => NightLight.setTime("to", hm)
            onDone: detail.view.keys.forceActiveFocus()
        }
    }
}
