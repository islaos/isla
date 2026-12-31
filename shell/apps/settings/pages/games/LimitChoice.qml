// A frame rate limit choice on the Games page: Off (or No limit), 30, 60, 90, 120, 144 and Custom, which shows a field for any rate from 1 to 1000 fps.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.control.states
import qs.settings
import "games.js" as Rules
import "../../../../services/i18n/fill.js" as Fill

// The global limit and each exception use it. Custom shows the field
// (Enter or Set keeps the rate typed); a rate set elsewhere that is not a
// preset shows as Custom with its field. `focused` lights the choice
// (Left and Right move it, as `step`), `fieldFocused` the field, which
// `edit` opens for typing. `picked(limit)` asks the owner to store it.
Column {
    id: choice

    property int value: 0
    property string none: qsTrId("settings.limitChoice.off")
    property string label: qsTrId("settings.limitChoice.frameRateLimit")
    property bool focused: false
    property bool fieldFocused: false
    property bool custom: false
    readonly property bool customShown: custom || !Rules.isPreset(value)

    signal picked(int limit)
    signal leave

    function step(dir) {
        segmented.move(dir);
    }

    function edit() {
        if (customShown)
            field.edit();
    }

    function choose(v) {
        if (v === "custom") {
            custom = true;
            field.text = value > 0 ? String(value) : "";
            field.failed = false;
            return;
        }
        custom = false;
        picked(v);
    }

    function keep(text) {
        const limit = Rules.parseLimit(text);
        field.failed = limit < 0;
        if (limit > 0)
            picked(limit);
    }

    spacing: 8

    Segmented {
        id: segmented

        label: choice.label
        options: Rules.limitOptions(choice.none)
        current: choice.customShown ? "custom" : choice.value
        focused: choice.focused
        onPicked: v => choice.choose(v)
    }

    Row {
        visible: choice.customShown
        spacing: 8

        SettingsField {
            id: field

            width: 132
            digits: true
            unit: "fps" // i18n: not text
            label: Fill.fill(qsTrId("settings.limitChoice.customRate"), [choice.label])
            placeholder: "75"
            text: choice.value > 0 ? String(choice.value) : ""
            focused: choice.fieldFocused
            onTyped: failed = false
            onSubmitted: text => choice.keep(text)
            onLeave: choice.leave()
        }

        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            small: true
            text: qsTrId("settings.limitChoice.set")
            onClicked: choice.keep(field.text)
        }

        ErrorLine {
            width: 220
            anchors.verticalCenter: parent.verticalCenter
            text: field.failed ? qsTrId("settings.limitChoice.aWholeNumberFrom1") : ""
        }
    }
}
