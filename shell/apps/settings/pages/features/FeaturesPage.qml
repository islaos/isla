pragma ComponentBehavior: Bound

// The Settings app's Features: every Isla feature by area with its line and keys, what is new since the last look first, a search that filters them in place, and a click or Enter that opens one.
import QtQuick
import qs.control
import qs.control.parts
import qs.services.guide
import qs.services.state
import "../../../../services/guide/features.js" as Registry
import "../../../../services/i18n/fill.js" as Sentence

// review/features-guide, direction A: the search field, then a group per
// area (Caption and 48 high rows), "New since you last looked" first
// while nothing is typed. The groups and rows are built once; a search
// only hides what it leaves out (a group it empties goes too), so a
// keystroke rebuilds nothing. Keys (the app's HubKeys): the field, then
// each group's lit rows. The page opening is a look at the features
// (Guide.markSeen), as the map's is; the field takes the keyboard.
ControlPage {
    id: page

    readonly property string query: search.query
    readonly property var fresh: Registry.all(IslaState.featureView).filter(e => Guide.newIds.includes(e.id))
    readonly property var blocks: [
        {
            id: "new",
            title: qsTrId("settings.featuresPage.newSinceYouLastLooked"),
            rows: fresh
        }
    ].concat(Registry.areas().map(a => ({
                id: a.id,
                title: a.title,
                rows: Registry.all(IslaState.featureView).filter(e => e.area === a.id)
            })))
    readonly property int total: Registry.all(IslaState.featureView).length
    readonly property int shownCount: query === "" ? total : Registry.all(IslaState.featureView).filter(e => Registry.matches(e, query)).length

    // The rows of `block` the search leaves (the New group hides while
    // searching).
    function lit(block) {
        if (block.id === "new")
            return query === "" ? block.rows : [];
        return query === "" ? block.rows : block.rows.filter(e => Registry.matches(e, query));
    }

    function open(entry) {
        if (entry.opens !== false)
            FeatureActions.run(entry.id, view.screenName, "settings");
    }

    // Down or Tab from the field: the keys go to the first lit row.
    function toList() {
        const first = blocks.find(b => lit(b).length > 0);
        if (!first)
            return;
        view.keys.on = true;
        view.keys.sectionName = first.id;
        view.keys.index = 0;
        view.keys.forceActiveFocus();
    }

    sections: [view.keys.group("find", 1, 1, () => search.focusInput())].concat(blocks.map(b => view.keys.group(b.id, lit(b).length, 1, i => page.open(lit(b)[i]))))

    onShownChanged: {
        if (!shown)
            return;
        Guide.markSeen();
        Qt.callLater(search.focusInput);
    }

    FeatureSearch {
        id: search

        width: parent.width
        count: page.query === "" ? qsTrId("settings.featuresPage.nFeatureS", page.total) : Sentence.fill(qsTrId("settings.featuresPage.of"), [page.shownCount, page.total])
        focused: page.view.keys.indexIn("find") === 0
        onLeave: dir => {
            if (dir > 0)
                page.toList();
        }
        onEscaped: SettingsApp.close()
    }

    Repeater {
        model: page.blocks

        delegate: Group {
            id: group

            required property var modelData
            required property int index
            // By id: a row's modelData is QML's copy of the entry, never
            // the same object as the registry's.
            readonly property var shownIds: page.lit(modelData).map(e => e.id)

            visible: shownIds.length > 0
            shown: page.shown
            delay: 80 + Math.min(index, 4) * 40

            Caption {
                text: group.modelData.title
            }

            Repeater {
                model: group.modelData.rows

                delegate: FeatureRow {
                    required property var modelData

                    readonly property int at: group.shownIds.indexOf(modelData.id)

                    entry: modelData
                    visible: at >= 0
                    focused: at >= 0 && page.view.keys.indexIn(group.modelData.id) === at
                    onClicked: page.open(modelData)
                }
            }
        }
    }
}
