// Actuation, rapid trigger and click haptics of the shown button, each with its line; linked, a change writes both.
import QtQuick
import qs.apps.settings.parts
import qs.control.display.levels

Column {
    id: sliders

    required property var device
    property string side: "Left" // i18n: not text
    property bool linked: true
    property int focusAt: -1
    readonly property var ids: ["actuation", "rapidTrigger", "haptics"]
    readonly property var all: [actuation, rapid, haptics]
    readonly property var rows: all.filter(row => row.present)
    readonly property bool dragging: all.some(row => row.dragging)

    // Before a write, so the linked state is kept as it was.
    signal touched

    function write(id, value) {
        touched();
        for (const side of linked ? ["Left", "Right"] : [sliders.side] // i18n: not text
        )
            device.set(id + side, value);
    }

    onFocusAtChanged: rows.forEach((row, i) => row.focused = i === focusAt)

    ClickSlider {
        id: actuation

        device: sliders.device
        control: "actuation" + sliders.side
        title: qsTrId("settings.mousePage.actuation")
        onPicked: value => sliders.write("actuation", value)
    }

    Hint {
        visible: actuation.present
        text: qsTrId("settings.mousePage.actuationHint")
    }

    ClickSlider {
        id: rapid

        device: sliders.device
        control: "rapidTrigger" + sliders.side
        title: qsTrId("settings.mousePage.rapidTrigger")
        onPicked: value => sliders.write("rapidTrigger", value)
    }

    Hint {
        visible: rapid.present
        text: qsTrId("settings.mousePage.rapidTriggerHint")
    }

    ClickSlider {
        id: haptics

        device: sliders.device
        control: "haptics" + sliders.side
        title: qsTrId("settings.mousePage.clickHaptics")
        zeroWord: qsTrId("settings.mousePage.off")
        onPicked: value => sliders.write("haptics", value)
    }

    Hint {
        visible: haptics.present
        text: qsTrId("settings.mousePage.hapticsHint")
    }
}
