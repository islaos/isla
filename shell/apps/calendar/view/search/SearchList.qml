pragma ComponentBehavior: Bound

// Search results in the main column: Upcoming (soonest first) and Past (latest first), the match marked, the first selected.
import QtQuick
import qs.apps.calendar.view.kit
import qs.apps.calendar.view.rows
import qs.services.state
import qs.services.system
import qs.ui.motion
import qs.ui.scroll
import "search-marks.js" as Marks
import "../kit/glyphs.js" as G

Item {
    id: search

    required property var view

    readonly property var groups: [[qsTrId("calendar.searchList.upcoming"), view.results.upcoming], [qsTrId("calendar.searchList.past"), view.results.past]].filter(g => g[1].length)
    readonly property string markColor: "" + Theme.mix(Theme.sheet, Theme.accent, 0.3)
    readonly property string inkColor: "" + Theme.ink
    readonly property string faintColor: "" + Theme.mix(Theme.sheet, Theme.ink, 0.34)

    // Up/Down pick a result into the pane; Enter keeps it and leaves the field.
    function handleKey(event) {
        const k = event.key;
        if (k !== Qt.Key_Up && k !== Qt.Key_Down && k !== Qt.Key_Return && k !== Qt.Key_Enter)
            return false;
        const ids = view.resultEvents.map(e => e.id);
        if (!ids.length)
            return k !== Qt.Key_Return && k !== Qt.Key_Enter;
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (view.selectedId !== "")
                view.select(view.selectedId);
            view.keysRequested();
            return true;
        }
        const i = ids.indexOf(view.selectedId);
        view.select(ids[Math.max(0, Math.min(ids.length - 1, i + (k === Qt.Key_Down ? 1 : -1)))]);
        return true;
    }

    EmptyState {
        anchors.fill: parent
        visible: search.view.search.trim() === ""
        glyph: G.magnify
        title: qsTrId("calendar.searchList.searchEveryAccount")
        text: qsTrId("calendar.searchList.titlePlaceDescriptionOrA")
    }
    EmptyState {
        anchors.fill: parent
        visible: search.view.search.trim() !== "" && !search.groups.length
        glyph: G.calSearch
        title: qsTrId("calendar.searchList.nothingFor").arg(search.view.search.trim())
        text: qsTrId("calendar.searchList.searchCoversTheVisibleCalendars")
    }

    MotionPane {}

    Flickable {
        id: scroller

        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: column.height + 22

        Column {
            id: column

            width: scroller.width

            Repeater {
                model: search.groups

                Column {
                    id: group

                    required property var modelData

                    width: column.width
                    bottomPadding: 8

                    Text {
                        height: 32
                        leftPadding: 10
                        verticalAlignment: Text.AlignVCenter
                        textFormat: Text.StyledText
                        text: "<b><font color=\"" + search.inkColor + "\">" + group.modelData[0] + "</font></b>&nbsp;<font color=\"" + search.faintColor + "\">· " + group.modelData[1].length + "</font>" // i18n: not text
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(13)
                        renderType: Theme.textRendering
                    }

                    Repeater {
                        model: group.modelData[1]

                        EventRow {
                            id: row

                            required property var modelData
                            readonly property var html: Marks.rows(modelData, search.markColor, search.inkColor, search.faintColor)

                            width: group.width
                            event: modelData.event
                            view: search.view
                            now: Clock.now
                            searchRow: true
                            titleHtml: html.title
                            snippetHtml: html.snippet
                            selected: search.view.selectedId === modelData.event.id
                            onClicked: search.view.select(modelData.event.id)
                        }
                    }
                }
            }
        }

        EdgeScroll {}
    }
}
