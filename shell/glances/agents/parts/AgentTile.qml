// An agent's project tile: the project's initial on a colour of its own, or the star while it waits or runs.
import QtQuick
import qs.services.state

// `size` square, radius a quarter of it. The colour comes from the
// project's name (one of six hues, the same for a project everywhere);
// `spark` swaps the initial for the activity star in `tone`.
Rectangle {
    id: tile

    property string project
    property real size: 38
    property bool spark: false
    property color tone: Theme.accent

    readonly property var hues: ["#5fb4f0", "#4fd1c5", "#5ccf8f", "#e8c547", "#f6a04d", "#c08ef0"]
    readonly property color hue: {
        let h = 0;
        for (let i = 0; i < project.length; i++)
            h = (h * 31 + project.charCodeAt(i)) % 997;
        return hues[h % hues.length];
    }

    width: size
    height: size
    radius: size / 4
    color: spark ? Qt.alpha(tone, 0.18) : Qt.alpha(hue, 0.22)

    Text {
        anchors.centerIn: parent
        visible: !tile.spark
        text: tile.project !== "" ? tile.project.charAt(0).toUpperCase() : "?"
        font.family: Theme.font
        font.pixelSize: Theme.fs(tile.size * 0.42)
        font.weight: Font.Bold
        color: tile.hue
        renderType: Theme.textRendering
    }

    Spark {
        anchors.centerIn: parent
        visible: tile.spark
        size: tile.size * 0.42
        color: tile.tone
    }
}
