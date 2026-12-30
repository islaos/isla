// The frame of an accounts island card: 420 wide, padded column, faded in by `shown`, risen on each step.
import QtQuick
import Quickshell
import qs.ui

// The host draws the black shape (radius 34) and sizes it from
// implicitHeight. `shown` drives one Reveal over the whole card, like the
// mock's views (no per row stagger, no scale), 60 ms after the shape
// starts to grow. Call rise() when the step changes.
FocusScope {
    id: frame

    property bool shown: false
    property real pad: 22
    property real gap: 14
    // Dev only (ISLA_DEV=1): the name the scene driver calls this card by.
    property string devName: ""
    default property alias content: column.data

    signal done

    function rise() {
        riser.play();
    }

    implicitWidth: 420
    implicitHeight: column.implicitHeight + 2 * pad

    Reveal {
        anchors.fill: parent
        shown: frame.shown
        delay: 60
        fromScale: 1

        Rise {
            id: riser

            anchors.fill: parent

            Column {
                id: column

                x: frame.pad
                y: frame.pad
                width: frame.width - 2 * frame.pad
                spacing: frame.gap
            }
        }
    }

    Loader {
        active: frame.devName !== "" && Quickshell.env("ISLA_DEV") === "1" // i18n: not text
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = frame.devName;
            item.screen = "";
            item.view = frame;
        }
    }
}
