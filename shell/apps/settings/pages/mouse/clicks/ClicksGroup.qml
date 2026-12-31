// Clicks: one setting for both buttons or one each, the depth drawing and the three stepped sliders.
import QtQuick
import qs.apps.settings.pages.mouse.art
import qs.control.parts
import qs.ui.motion
import "session.js" as Session

// Keyboard stops: the switch, the button picker while unlinked, the
// sliders, then "Hold to try".
Group {
    id: group

    required property var device
    property int focusIndex: -1
    property var picked: Session.linked
    property string side: Session.side
    readonly property bool linked: picked ?? sliders.ids.every(id => device?.value(id + "Left") === device?.value(id + "Right")) // i18n: not text
    readonly property var stopList: ["linked"].concat(linked ? [] : ["side"], sliders.rows.map((row, i) => i), ["try"])
    readonly property int stops: device?.online ? stopList.length : 0
    readonly property var at: stopList[focusIndex]
    // Under 520 the drawing goes on top.
    readonly property bool stacked: width < 520

    function link(on) {
        picked = Session.linked = on;
        if (!on)
            return;
        side = Session.side = "Left"; // i18n: not text
        for (const id of sliders.ids)
            if (device.has(id + "Right")) // i18n: not text
                device.set(id + "Right", device.value(id + "Left")); // i18n: not text
    }

    function pickSide(value) {
        side = Session.side = value;
    }

    function activate(i) {
        if (stopList[i] === "linked")
            same.flip();
        else if (stopList[i] === "try")
            drawing.tap();
    }

    function adjust(i, dir) {
        const stop = stopList[i];
        if (stop === "side")
            sides.move(dir);
        else if (typeof stop === "number")
            sliders.rows[stop].adjust(dir);
        else
            return false;
        return true;
    }

    HoverHandler {
        id: hover
    }

    Caption {
        text: qsTrId("settings.mousePage.clicks")
    }

    SwitchRow {
        id: same

        title: qsTrId("settings.mousePage.sameForLeftAndRight")
        sub: group.linked ? qsTrId("settings.mousePage.bothButtons") : qsTrId("settings.mousePage.eachButton")
        checked: group.linked
        focused: group.at === "linked"
        onToggled: value => group.link(value)
    }

    ButtonPicker {
        id: sides

        visible: !group.linked
        current: group.side
        focused: group.at === "side"
        onPicked: value => group.pickSide(value)
    }

    Item {
        width: parent.width
        implicitHeight: group.stacked ? drawing.height + 8 + sliders.height : Math.max(drawing.height + 4, sliders.height)

        ClickDepth {
            id: drawing

            x: group.stacked ? (parent.width - width) / 2 : 4
            actuation: group.device?.value("actuation" + group.side, 1) ?? 1
            rapidTrigger: group.device?.value("rapidTrigger" + group.side, 0) ?? 0
            haptics: group.device?.value("haptics" + group.side, 0) ?? 0
            max: group.device?.controls["actuation" + group.side]?.max ?? 10
            dragged: sliders.dragging
            focused: group.at === "try"
            gate: MotionGate {
                item: group
                hovered: hover.hovered
                focused: group.focusIndex >= 0
                watched: group.device?.controls
            }
        }

        ClickSliders {
            id: sliders

            x: group.stacked ? 0 : 188
            y: group.stacked ? drawing.height + 8 : 0
            width: parent.width - x
            device: group.device
            side: group.side
            linked: group.linked
            focusAt: typeof group.at === "number" ? group.at : -1
            onTouched: group.picked = Session.linked = group.linked
        }
    }
}
