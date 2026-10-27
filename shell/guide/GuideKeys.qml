// The Features map's hold on the keyboard: whether its overlay has it (what a row runs waits for it to let go), and the map closing once the keyboard leaves it.
import QtQuick
import qs.services.guide

// The keys themselves go to the card's search field (GuideField), which
// has the focus while the map is up; this watches only the window.
Item {
    id: keys

    property bool up: false
    // The overlay has had the keyboard since it came up.
    property bool held: false

    readonly property bool hasKeys: up && Window.active
    readonly property bool windowActive: Window.active

    onWindowActiveChanged: Guide.holdsKeys = windowActive
    Component.onDestruction: {
        if (windowActive)
            Guide.holdsKeys = false;
        if (up)
            Guide.close();
    }

    onUpChanged: held = false
    onHasKeysChanged: {
        if (hasKeys)
            held = true;
        else if (held && up)
            Guide.close();
    }
}
