pragma ComponentBehavior: Bound

// The Focus page's sites: each blocked domain with Remove, and a field that adds one (a link or a bare name; www. and the path go).
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.focus
import qs.services.state

// A site blocks its common subdomains too (www., m., mobile., api., ...;
// modules/focus). Keyboard stops (`focusAt`): each site's Remove, then
// the field (Enter types).
Group {
    id: group

    property int focusAt: -1
    property bool failed: false
    readonly property int count: FocusConfig.sites.length

    signal leave

    function press(i) {
        if (i < count)
            (rows.itemAt(i) as EntryRow)?.press();
        else
            field.edit();
    }

    function add(text) {
        failed = FocusConfig.domain(text) === "";
        if (failed)
            return;
        FocusConfig.addSite(text);
        field.text = "";
    }

    Caption {
        text: qsTrId("settings.sitesGroup.sites")
    }

    Repeater {
        id: rows

        model: FocusConfig.sites

        delegate: EntryRow {
            required property string modelData
            required property int index

            glyph: Theme.glyph.web
            title: modelData
            sub: qsTrId("settings.sitesGroup.andItsWwwMAnd")
            removable: FocusConfig.canNarrow
            focused: group.focusAt === index
            onRemoved: FocusConfig.removeSite(modelData)
        }
    }

    Item {
        width: parent.width
        height: field.height + 16

        SettingsField {
            id: field

            x: 12
            y: 8
            width: parent.width - 24
            glyph: Theme.glyph.plus
            label: qsTrId("settings.sitesGroup.addASite")
            placeholder: qsTrId("settings.sitesGroup.addASiteLikeYoutube")
            failed: group.failed
            focused: group.focusAt === group.count
            onTyped: group.failed = false
            onSubmitted: text => group.add(text)
            onLeave: group.leave()
        }
    }

    Hint {
        text: group.failed ? qsTrId("settings.sitesGroup.thatIsntASitesAddress") : ""
    }
}
