pragma ComponentBehavior: Bound

// The Control center's Sound page: the output and input with their pick lists, volumes and the input level, then each app's volume and output; in the Settings app, the cards' profiles and the sample rate last.
import QtQuick
import Quickshell.Services.Pipewire
import qs.control
import qs.control.parts
import qs.services.audio
import qs.services.state

// HANDOFF "Sound page". Head: back (to the front, or to the panel when it
// opened here), "Sound", the output's name, and a `tune` round button to
// the front. Every node it shows is tracked while it is on screen (their
// volumes read 0 otherwise); none once it is gone. "More settings" opens
// the Settings app's Sound, which hosts this page with the cards group
// (CardsGroup) last.
ControlPage {
    id: page

    title: qsTrId("control.soundPage.sound")
    sub: Audio.output ? Audio.name(Audio.output) : qsTrId("control.soundPage.noOutput")
    trailing: Component {
        RoundButton {
            label: qsTrId("control.soundPage.controlCenter")
            glyph: Theme.glyph.tune
            onClicked: page.view.front()
        }
    }
    sections: [view.keys.group("output", outGroup.stops, 1, i => outGroup.activate(i), (i, dir) => outGroup.adjust(i, dir)), view.keys.group("input", inGroup.stops, 1, i => inGroup.activate(i), (i, dir) => inGroup.adjust(i, dir)), view.keys.group("apps", Audio.streams.length * 2, 1, i => page.pressApp(i), (i, dir) => page.adjustApp(i, dir)), view.keys.group("more", more.stops, 1, () => more.clicked())].concat(embedded ? [view.keys.group("cards", page.extra?.stops ?? 0, 1, i => page.extra.activate(i), (i, dir) => page.extra.adjust(i, dir))] : [])
    // The Settings app's cards group, untyped: its stops and keys.
    readonly property var extra: cards.item

    function pressApp(i) {
        const a = apps.itemAt(Math.floor(i / 2)) as AppStream;
        if (a && i % 2 === 1)
            a.cycle();
    }

    function adjustApp(i, dir) {
        const a = apps.itemAt(Math.floor(i / 2)) as AppStream;
        if (!a || i % 2 === 1)
            return false;
        a.step(dir);
        return true;
    }

    PwObjectTracker {
        objects: Audio.outputs.concat(Audio.inputs, Audio.streams)
    }

    DeviceGroup {
        id: outGroup

        view: page.view
        shown: page.shown
        delay: 80
        focusIndex: page.view.keys.indexIn("output")
    }

    DeviceGroup {
        id: inGroup

        view: page.view
        input: true
        shown: page.shown
        delay: 120
        focusIndex: page.view.keys.indexIn("input")
    }

    Group {
        shown: page.shown
        delay: 160

        Caption {
            text: qsTrId("control.soundPage.apps")
        }

        Repeater {
            id: apps

            model: Audio.streams

            delegate: AppStream {
                required property var modelData
                required property int index

                readonly property int stop: page.view.keys.indexIn("apps") - index * 2

                stream: modelData
                focusIndex: stop === 0 || stop === 1 ? stop : -1
            }
        }

        Text {
            x: 12
            width: parent.width - 24
            visible: Audio.streams.length === 0
            topPadding: 8
            bottomPadding: 12
            wrapMode: Text.WordWrap
            lineHeight: Math.round(20 * Theme.text)
            lineHeightMode: Text.FixedHeight
            text: qsTrId("control.soundPage.appsThatPlaySoundShow")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        MoreRow {
            id: more

            view: page.view
            section: "sound"
            sub: qsTrId("control.soundPage.cardProfilesSampleRate")
            focused: page.view.keys.indexIn("more") === 0
        }
    }

    // The host's component (the Settings app's CardsGroup), so the
    // Control center never compiles its types.
    Loader {
        id: cards

        width: parent.width
        active: page.embedded
        visible: active
        sourceComponent: page.view.extras?.sound ?? null
        onLoaded: {
            item.shown = Qt.binding(() => page.shown);
            item.delay = 200;
            item.focusIndex = Qt.binding(() => page.view.keys.indexIn("cards"));
        }
    }
}
