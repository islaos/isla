// The Settings app's Camera: the floating camera's switch, which camera it shows and how well, its frame, and its picture.
import QtQuick
import qs.apps.settings.parts
import qs.control
import qs.control.parts
import qs.services.camera
import qs.services.state

// Every control writes FloatingCamera's settings, which an open camera
// follows at once. Keyboard stops: the switch, each camera, the quality,
// the frame's four, then the picture's eight (Left and Right move a
// slider or a choice). The page reads the list of cameras and never opens
// one by itself.
ControlPage {
    id: page

    sections: [view.keys.group("open", 1, 1, () => power.flip()), view.keys.group("device", source.count, 1, i => source.pick(i)), view.keys.group("quality", 1, 1, () => {}, (i, dir) => source.adjust(dir)), view.keys.group("frame", 4, 1, () => {}, (i, dir) => frame.adjust(i, dir)), view.keys.group("picture", 8, 1, i => picture.press(i), (i, dir) => picture.adjust(i, dir))]

    function stateLine() {
        if (!FloatingCamera.open)
            return IslaState.keyText("camera") ? qsTrId("settings.cameraPage.offOpensItToo").arg(IslaState.keyText("camera")) : qsTrId("settings.cameraPage.off"); // i18n: not text
        if (FloatingCamera.problem === "missing")
            return qsTrId("settings.cameraPage.openButNoCameraWas");
        if (FloatingCamera.problem === "busy")
            return qsTrId("settings.cameraPage.openButTheCameraIs");
        return IslaState.keyText("camera") ? qsTrId("settings.cameraPage.onScreenClosesItToo").arg(IslaState.keyText("camera")) : qsTrId("settings.cameraPage.onScreen"); // i18n: not text
    }

    Group {
        shown: page.shown
        delay: 40

        SwitchRow {
            id: power

            glyph: Theme.glyph.camera
            glyphColor: FloatingCamera.open ? Theme.accent : Theme.ink
            title: qsTrId("settings.cameraPage.floatingCamera")
            sub: page.stateLine()
            checked: FloatingCamera.open
            focused: page.view.keys.indexIn("open") === 0
            onToggled: value => value ? FloatingCamera.show() : FloatingCamera.hide()
        }

        Hint {
            topPadding: 4
            text: qsTrId("settings.cameraPage.onTheCameraItselfDrag")
        }
    }

    SourceGroup {
        id: source

        shown: page.shown
        delay: 80
        deviceAt: page.view.keys.indexIn("device")
        qualityAt: page.view.keys.indexIn("quality")
    }

    FrameGroup {
        id: frame

        shown: page.shown
        delay: 120
        focusAt: page.view.keys.indexIn("frame")
    }

    PictureGroup {
        id: picture

        shown: page.shown
        delay: 160
        focusAt: page.view.keys.indexIn("picture")
    }
}
