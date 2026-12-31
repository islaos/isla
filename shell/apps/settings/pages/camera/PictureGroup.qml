// The Camera page's picture: mirroring, zoom and framing, the color adjustments, and putting them back.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.camera
import qs.services.state

// Eight keyboard stops: mirror, the six sliders, then Reset.
Group {
    id: group

    property int focusAt: -1
    readonly property var sliders: [zoom, across, down, brightness, contrast, saturation]

    function press(i) {
        if (i === 0)
            mirror.flip();
        else if (i === 7)
            reset.press();
    }

    function adjust(i, dir) {
        if (i < 1 || i > 6)
            return false;
        sliders[i - 1].step(dir);
        return true;
    }

    // -100 to 100, with its sign.
    function signed(value) {
        const n = Math.round(value * 100);
        return n > 0 ? "+" + n : String(n);
    }

    Caption {
        text: qsTrId("settings.pictureGroup.picture")
    }

    SwitchRow {
        id: mirror

        glyph: Theme.glyph.flipHorizontal
        title: qsTrId("settings.pictureGroup.mirror")
        sub: qsTrId("settings.pictureGroup.showsYouAsAMirror")
        checked: FloatingCamera.settings.mirror
        focused: group.focusAt === 0
        onToggled: value => FloatingCamera.set("mirror", value)
    }

    LevelRow {
        id: zoom

        key: "zoom"
        title: qsTrId("settings.pictureGroup.zoom")
        focused: group.focusAt === 1
        format: value => value.toFixed(1) + "×"
    }

    LevelRow {
        id: across

        key: "x"
        title: qsTrId("settings.pictureGroup.leftToRight")
        focused: group.focusAt === 2
        format: value => group.signed(value)
    }

    LevelRow {
        id: down

        key: "y"
        title: qsTrId("settings.pictureGroup.topToBottom")
        focused: group.focusAt === 3
        format: value => group.signed(value)
    }

    LevelRow {
        id: brightness

        key: "brightness"
        title: qsTrId("settings.pictureGroup.brightness")
        focused: group.focusAt === 4
        format: value => group.signed(value)
    }

    LevelRow {
        id: contrast

        key: "contrast"
        title: qsTrId("settings.pictureGroup.contrast")
        focused: group.focusAt === 5
        format: value => group.signed(value)
    }

    LevelRow {
        id: saturation

        key: "saturation"
        title: qsTrId("settings.pictureGroup.saturation")
        focused: group.focusAt === 6
        format: value => group.signed(value)
    }

    InfoRow {
        title: qsTrId("settings.pictureGroup.resetPicture")
        sub: qsTrId("settings.pictureGroup.zoomFramingAndColorNot")

        PillButton {
            id: reset

            small: true
            text: qsTrId("settings.pictureGroup.reset")
            focused: group.focusAt === 7
            onClicked: FloatingCamera.resetPicture()
        }
    }
}
