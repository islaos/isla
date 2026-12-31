pragma ComponentBehavior: Bound

// One profile: its name (opens Save over and Delete) and summary, then Apply, the relay, or Applied.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.state
import qs.ui
import qs.ui.motion

// Keyboard stops come from the page as `stop`: "open", "apply", "over" or
// "delete", "" for none.
Column {
    id: row

    required property var profile
    property string line
    property bool on: false
    property bool open: false
    property bool applying: false
    property string stop

    signal toggled
    signal apply
    signal saveOver
    signal remove

    width: parent ? parent.width : 0

    ProfileHead {
        name: row.profile.name
        line: row.line
        on: row.on
        open: row.open
        applying: row.applying
        stop: row.stop
        onToggled: row.toggled()
        onApply: row.apply()
    }

    Drop {
        open: row.open
        label: row.profile.name
        content: ProfileActions {
            stop: row.stop
            onSaveOver: row.saveOver()
            onRemove: row.remove()
        }
    }
}
