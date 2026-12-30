pragma ComponentBehavior: Bound

// The Wallhaven page's API key form, built only while open: the page opens without its rows and controls (a stall on a slow CPU otherwise).
import QtQuick
import qs.control.forms
import qs.services.wallhaven

Loader {
    id: loader

    required property var page

    width: parent.width
    active: loader.page.keyOpen
    visible: active

    sourceComponent: KeyForm {
        service: Wallhaven
        hint: qsTr("Your key is under Account settings on wallhaven.cc. It lets NSFW results show, and Isla keeps it in the keyring, never in its files.")
        shown: loader.page.shown
        delay: 0
        focusIndex: loader.page.view.keys.indexIn("key")
        onClosed: loader.page.toggleKey()
        onLeave: dir => loader.page.backToKeys("key", dir > 0 ? 1 : 0)
    }
}
