pragma Singleton

// Asks the island of one monitor to float its confirm toast under the body (the views only say what to confirm).
import QtQuick

QtObject {
    property string screenName: ""
    property string text: ""
    property string label: ""
    property var action: null
    // Counts the asks, so the same words twice still show again.
    property int serial: 0

    signal asked

    // `label` and `act` add the quiet accent button (Undo).
    function show(screen, words, label, act) {
        screenName = screen;
        text = words;
        this.label = label ?? "";
        action = act ?? null;
        serial++;
        asked();
    }
}
