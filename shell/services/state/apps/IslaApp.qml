// One of the island's own apps (IslaState.apps): a dock button and a launcher result.

import QtQuick
import Quickshell

QtObject {
    required property string name
    // `name` as the launcher shows it: `name` itself stays the app's key.
    property string title: name
    // Nerd Font glyph, drawn when the icon theme has no `icon`.
    required property string glyph
    // Icon theme name; drawn instead of the glyph when the theme has it.
    // The hover panel's dock draws its white "isla-mono-<icon>" twin.
    property string icon
    // A web app running in the background (IslaState.webApps): the id the
    // dock's right-click menu reloads it by ("whatsapp", "discord"), "" for
    // the rest.
    property string webApp
    // An app that is a desktop entry's window (a Chrome web app the host
    // installs): that entry's id, which the launcher then lists as this app
    // instead of on its own; "" for the rest. Without the entry on this
    // host the app is left out (`available`).
    property string desktopEntry
    readonly property var entry: desktopEntry !== "" ? DesktopEntries.applications.values.find(e => e.id === desktopEntry) ?? null : null
    readonly property string iconSource: icon !== "" ? Quickshell.iconPath(icon, true) : ""
    // Keybind hint shown on hover, e.g. "Super+W".
    property string shortcut
    property string description
    // Extra launcher search terms.
    property var keywords: []
    // Count badge on the dock button when above 0.
    property int unread: 0
    // Running in the background (a web app's page, a music player): a dot
    // under the dock button.
    property bool running: false
    // A button in the hub's app row; Settings is not, the panel's tools
    // have it.
    property bool inHub: true
    // Turned on (Spotify: Island settings; a `desktopEntry` app: its entry
    // installed); off, IslaState.apps leaves it out of the dock and the
    // launcher.
    property bool available: desktopEntry === "" || entry !== null

    // Emitted to open the app's view on `screen` (an output name).
    signal openRequested(string screen)
    // Emitted to stop a background app (a web app's page), from the dock's
    // right-click menu.
    signal quitRequested
}
