// The Settings app's Mouse: the Logitech mouse found, its state and battery, its sensitivity and its clicks.
import QtQuick
import qs.apps.settings.pages.devices
import qs.apps.settings.pages.mouse.clicks
import qs.apps.settings.pages.mouse.sensitivity
import qs.control
import qs.services.peripherals
import qs.services.state

// A group is there only for what the mouse answers. Asleep, the groups
// under the head show their last values and take nothing.
ControlPage {
    id: page

    readonly property var mouse: Peripherals.mouse
    readonly property bool online: mouse?.online ?? false
    readonly property bool hasProfile: mouse?.has("onboardProfile") ?? false
    readonly property bool own: mouse?.value("onboardProfile", false) === true

    function focusScale() {
        view.toast(qsTrId("settings.mousePage.islaSetsNow"));
        view.keys.sectionName = "sensitivity"; // i18n: not text
        view.keys.index = Math.max(0, sensitivity.stopList.indexOf("scale"));
    }

    sections: [on.section, view.keys.group("memory", banner.stops, 1, () => banner.activate()), view.keys.group("sensitivity", sensitivity.stops, 1, i => sensitivity.activate(i), (i, dir) => sensitivity.adjust(i, dir)), view.keys.group("clicks", clicks.stops, 1, i => clicks.activate(i), (i, dir) => clicks.adjust(i, dir)), view.keys.group("own", back.stops, 1, () => back.activate())]

    DeviceHead {
        shown: page.shown
        delay: 40
        device: page.mouse
        glyph: Theme.glyph.mouse
    }

    ProfileOnRow {
        id: on

        view: page.view
        shown: page.shown
        delay: 60
    }

    Column {
        width: parent ? parent.width : 0
        spacing: 12
        enabled: page.online
        opacity: page.online ? 1 : 0.45

        OwnProfileGroup {
            id: banner

            device: page.mouse
            shown: page.shown && page.own
            delay: 80
            focused: page.view.keys.indexIn("memory") === 0
            onTaken: page.focusScale()
        }

        SensitivityGroup {
            id: sensitivity

            device: page.mouse
            visible: progress > 0.001 && (hasDpi || hasRate)
            shown: page.shown
            delay: 120
            focusIndex: page.view.keys.indexIn("sensitivity")
            onLeave: page.view.keys.forceActiveFocus()
        }

        ClicksGroup {
            id: clicks

            device: page.mouse
            visible: progress > 0.001 && (page.mouse?.has("actuationLeft") ?? false)
            shown: page.shown
            delay: 160
            focusIndex: page.view.keys.indexIn("clicks")
        }

        UseOwnGroup {
            id: back

            device: page.mouse
            shown: page.shown && page.hasProfile && !page.own
            delay: 200
            focused: page.view.keys.indexIn("own") === 0
        }
    }
}
