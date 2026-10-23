// Hover tooltips for a row of buttons: tracks the hovered one, waits a beat on a fresh hover and slides between buttons.
import QtQuick

// Fills the row it is dropped in; buttons call track(button, hovered) and
// carry `tipTitle` and `tipHint`. The tooltip names the hovered button and
// outlives the hover, so it fades out with its text. A sweep along the
// row moves a shown tooltip at once; a fresh hover waits 300 ms, so
// passing over the row does not flash one.
Item {
    id: tips

    property var hoveredButton: null
    property var tipButton: null
    property bool tipShown: false

    function track(button, hovered) {
        if (hovered)
            hoveredButton = button;
        else if (hoveredButton === button)
            hoveredButton = null;
    }

    // A menu takes the tooltip's place.
    function hide() {
        tipDelay.stop();
        tipShown = false;
    }

    anchors.fill: parent

    onHoveredButtonChanged: {
        if (hoveredButton === null) {
            hide();
        } else if (tipShown) {
            tipButton = hoveredButton;
        } else {
            tipDelay.restart();
        }
    }

    Timer {
        id: tipDelay

        interval: 300
        onTriggered: {
            tips.tipButton = tips.hoveredButton;
            tips.tipShown = true;
        }
    }

    DockTip {
        target: tips.tipButton
        shown: tips.tipShown
    }
}
