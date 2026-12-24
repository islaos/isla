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
        text: qsTr("Picture")
    }

    SwitchRow {
        id: mirror

        glyph: Theme.glyph.flipHorizontal
        title: qsTr("Mirror")
        sub: qsTr("Shows you as a mirror does")
        checked: FloatingCamera.settings.mirror
        focused: group.focusAt === 0
        onToggled: value => FloatingCamera.set("mirror", value)
    }

    LevelRow {
        id: zoom

        key: "zoom"
        title: qsTr("Zoom")
        focused: group.focusAt === 1
        format: value => value.toFixed(1) + "×"
    }

    LevelRow {
        id: across

        key: "x"
        title: qsTr("Left to right")
        focused: group.focusAt === 2
        format: value => group.signed(value)
    }

    LevelRow {
        id: down

        key: "y"
        title: qsTr("Top to bottom")
        focused: group.focusAt === 3
        format: value => group.signed(value)
    }

    LevelRow {
        id: brightness

        key: "brightness"
        title: qsTr("Brightness")
        focused: group.focusAt === 4
        format: value => group.signed(value)
    }

    LevelRow {
        id: contrast

        key: "contrast"
        title: qsTr("Contrast")
        focused: group.focusAt === 5
        format: value => group.signed(value)
    }

    LevelRow {
        id: saturation

        key: "saturation"
        title: qsTr("Saturation")
        focused: group.focusAt === 6
        format: value => group.signed(value)
    }

    InfoRow {
        title: qsTr("Reset picture")
        sub: qsTr("Zoom, framing and color, not the frame")

        PillButton {
            id: reset

            small: true
            text: qsTr("Reset")
            focused: group.focusAt === 7
            onClicked: FloatingCamera.resetPicture()
        }
    }
}
