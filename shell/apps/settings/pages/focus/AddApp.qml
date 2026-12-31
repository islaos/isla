pragma ComponentBehavior: Bound

// The Focus page's Add app picker: a search over the desktop's apps (the launcher's index), and the typed text as a window class for apps without one (Waydroid's).
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.desktop
import qs.services.focus
import qs.services.state
import "../../../../services/i18n/fill.js" as Fill

// An app is blocked by its Hyprland window class: an entry's
// StartupWMClass, else its desktop id. Empty, the search lists the apps
// with a window open. At most 8 show. Keyboard stops (`focusAt`, -1 for
// none): the search (Enter picks the first row), then each row.
Column {
    id: picker

    property int focusAt: -1
    property string query: ""

    // The island's own apps (Spotify, the web apps) are views, not
    // windows: only desktop entries.
    readonly property var matches: AppIndex.search(query).filter(r => r.entry !== null).slice(0, 8)
    readonly property string typedClass: FocusConfig.appClass(query)
    readonly property var rows: {
        const out = matches.map(r => ({
                    name: r.entry.name,
                    cls: picker.classOf(r.entry)
                }));
        if (typedClass !== "" && !out.some(r => r.cls.toLowerCase() === typedClass.toLowerCase()))
            out.push({
                name: "",
                cls: typedClass
            });
        return out;
    }
    readonly property int stops: 1 + rows.length

    signal added
    signal leave

    function classOf(entry) {
        return entry.startupClass !== "" ? entry.startupClass : entry.id;
    }

    function open() {
        query = "";
        search.text = "";
        search.edit();
    }

    function press(i) {
        if (i === 0)
            search.edit();
        else
            pick(rows[i - 1]);
    }

    function pick(row) {
        if (!row || FocusConfig.hasApp(row.cls))
            return;
        FocusConfig.addApp(row.name || row.cls, row.cls);
        added();
    }

    width: parent ? parent.width : 0
    spacing: 4
    bottomPadding: 8

    SettingsField {
        id: search

        x: 12
        width: parent.width - 24
        glyph: Theme.glyph.search
        label: qsTrId("settings.addApp.searchAppsOrTypeA")
        placeholder: qsTrId("settings.addApp.searchAppsOrTypeA")
        focused: picker.focusAt === 0
        onTyped: text => picker.query = text
        onSubmitted: picker.pick(picker.rows[0])
        onLeave: picker.leave()
    }

    Repeater {
        model: picker.rows

        delegate: ListRow {
            required property var modelData
            required property int index
            readonly property bool taken: FocusConfig.hasApp(modelData.cls)

            compact: true
            glyph: modelData.name === "" ? Theme.glyph.window : Theme.glyph.program
            glyphColor: Theme.inkDim
            title: modelData.name === "" ? Fill.fill(qsTrId("settings.addApp.windowClass"), [modelData.cls]) : modelData.name
            sub: taken ? qsTrId("settings.addApp.alreadyBlocked") : modelData.name === "" ? qsTrId("settings.addApp.forAnAppWithNo") : modelData.cls
            focused: picker.focusAt === index + 1
            onClicked: picker.pick(modelData)
        }
    }

    Hint {
        topPadding: 4
        text: picker.query.trim() === "" && picker.rows.length === 0 ? qsTrId("settings.addApp.typeAnAppsNameApps") : ""
    }
}
