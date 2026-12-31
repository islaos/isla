pragma ComponentBehavior: Bound

// The Focus page's apps: each blocked app with its window class and Remove, and Add app with its picker.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.focus
import qs.services.state
import "../../../../services/i18n/fill.js" as Fill

// While the block is up a blocked app's windows close as they open, with
// a short note on the island (FocusGuard). Keyboard stops (`focusAt`):
// each app's Remove, Add app, then the picker's (`pickerAt`).
Group {
    id: group

    property int focusAt: -1
    property int pickerAt: -1
    property bool adding: false
    readonly property int count: FocusConfig.apps.length
    readonly property int pickerStops: adding ? picker.stops : 0

    signal leave

    function press(i) {
        if (i < count)
            (rows.itemAt(i) as EntryRow)?.press();
        else
            toggle();
    }

    function pickerPress(i) {
        picker.press(i);
    }

    function toggle() {
        adding = !adding;
        if (adding)
            picker.open();
        else
            leave();
    }

    Caption {
        text: qsTrId("settings.appsGroup.apps")
    }

    Hint {
        text: group.count === 0 ? qsTrId("settings.appsGroup.noneYetABlockedApps") : ""
    }

    Repeater {
        id: rows

        model: FocusConfig.apps

        delegate: EntryRow {
            required property var modelData
            required property int index

            glyph: Theme.glyph.program
            title: modelData.name
            sub: Fill.fill(qsTrId("settings.appsGroup.windowClass"), [modelData.class])
            removable: FocusConfig.canNarrow
            focused: group.focusAt === index
            onRemoved: FocusConfig.removeApp(modelData.class)
        }
    }

    Item {
        width: parent.width
        height: add.height + 16

        PillButton {
            id: add

            x: 12
            y: 8
            width: parent.width - 24
            small: true
            text: group.adding ? qsTrId("settings.appsGroup.closeAddApp") : qsTrId("settings.appsGroup.addApp")
            focused: group.focusAt === group.count
            onClicked: group.toggle()
        }
    }

    AddApp {
        id: picker

        visible: group.adding
        focusAt: group.pickerAt
        onAdded: group.toggle()
        onLeave: group.leave()
    }
}
