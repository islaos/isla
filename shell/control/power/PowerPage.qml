pragma ComponentBehavior: Bound

// The Control center's Power page: the power mode, the controls plugins add, Keep awake and the session actions.
import QtQuick
import qs.control
import qs.control.parts
import qs.services.plugins.registry
import qs.services.power
import qs.services.state

// HANDOFF "Slice 4" (concept scene `cc-power`). Head: back, "Power", the
// mode ("Performance, kept awake" while Keep awake is on) and a `tune`
// round button to the front. Opened by the hub's power tool, the Power
// mode, Keep awake and Game mode tiles' chevrons, and IPC openControl
// power. The Settings app hosts it as is (Power), with no More settings.
ControlPage {
    id: page

    readonly property var controls: PluginRegistry.controls.filter(c => c.page === "power") // i18n: not text

    //: Page title: energy settings, not a power switch
    title: qsTrId("control.powerPage.power")
    sub: KeepAwake.on ? qsTrId("control.powerPage.keptAwake").arg(Power.name(Power.mode)) : Power.name(Power.mode)
    trailing: Component {
        RoundButton {
            label: qsTrId("control.powerPage.controlCenter")
            glyph: Theme.glyph.tune
            onClicked: page.view.front()
        }
    }
    sections: [page.view.keys.group("mode", modes.stops.length, modes.stops.length, i => modes.activate(i))].concat(controls.map(c => controlKeys(c)), [page.view.keys.group("awake", awake.stops, 1, i => awake.activate(i), (i, dir) => awake.adjust(i, dir)), page.view.keys.group("session", 5, 5, i => session.activate(i))])

    // A control's keyboard section, skipped while it cannot be changed.
    function controlKeys(control) {
        const options = PluginRegistry.options(control);
        return view.keys.group(control.name, control.available ? options.length : 0, options.length, i => PluginRegistry.pick(control, options[i].value));
    }

    ModeGroup {
        id: modes

        shown: page.shown
        delay: 80
        focusIndex: page.view.keys.indexIn("mode")
    }

    Repeater {
        model: page.controls

        delegate: PluginGroup {
            required property var modelData

            control: modelData
            shown: page.shown
            delay: 100
            focusIndex: page.view.keys.indexIn(modelData.name)
        }
    }

    AwakeGroup {
        id: awake

        shown: page.shown
        live: page.shown
        delay: 120
        focusIndex: page.view.keys.indexIn("awake")
    }

    SessionGroup {
        id: session

        view: page.view
        shown: page.shown
        delay: 160
        focusIndex: page.view.keys.indexIn("session")
    }
}
