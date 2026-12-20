// The sort button of the browser bar for the page on top, with the loading progress of a sort that fetches every page.
import QtQuick
import qs.apps.spotify.browse
import qs.apps.spotify.browse.results.kit
import "../nav/pages.js" as Pages

SortButton {
    id: sort

    required property Browser owner

    // The page is mutated in place: revision re-reads it.
    readonly property var page: owner.page && owner.pageStack.revision >= 0 ? owner.page : null

    label: page ? Pages.sortLabel(page.sort) : ""
    loaded: page && page.progress >= 0 ? page.progress : -1
    total: page ? page.total : 0
    onClicked: owner.cycleSort()
}
