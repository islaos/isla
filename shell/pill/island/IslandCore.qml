// The morphing shape of one island: its hover, the Activity views and the app flier.
import QtQuick
import qs.pill
import qs.pill.flight
import qs.ui

IslaShape {
    id: shape

    required property var win
    required property var motion
    required property var deck
    required property var picker

    readonly property alias body: body

    // On the shape itself, so it stays hovered over every child, buttons
    // included. Hover holds the idle timer (and, with the hover setting on
    // "expand", wakes Home).
    HoverHandler {
        onHoveredChanged: shape.deck.pillHovered = hovered
    }

    IslandViews {
        id: body

        x: shape.shoulder
        width: shape.bodyWidth
        height: shape.bodyHeight
        clip: true
        deck: shape.deck
        screenName: shape.win.screenName
        output: shape.win.modelData
        launcherHere: shape.win.launcherHere
        picker: shape.picker
    }

    // The launched app's icon, flying between its tile and the header.
    AppFlier {
        shape: shape
        screenName: shape.win.screenName
        opened: shape.win.appOpen && !shape.win.launcherHere
        homeOpen: shape.win.current === body.expanded
    }
}
