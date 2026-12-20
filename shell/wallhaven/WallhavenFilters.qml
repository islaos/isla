pragma ComponentBehavior: Bound

// The Wallhaven page's filters group, built only while open.
import QtQuick
import qs.wallhaven.filters

Loader {
    id: loader

    required property var page

    width: parent.width
    active: loader.page.filtersOpen
    visible: active

    sourceComponent: FiltersGroup {
        shown: loader.page.shown
        delay: 0
        focusIndex: loader.page.view.keys.indexIn("filters")
        onDone: loader.page.backToKeys("filters", 6)
    }
}

