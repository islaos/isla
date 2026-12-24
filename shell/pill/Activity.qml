// One island presentation; the wanted Activity with the highest priority is the one on screen.
import QtQuick

// One presentation of the island: the resting pill, the hover panel, the
// launcher, a notification, or any view added later.
//
// Every Activity placed directly in the island body is a candidate. Of those
// that are `wanted`, the one with the highest `priority` is on screen, and
// the pill springs to its implicit size and `radius`. A new state is one
// more Activity child in island/IslandViews; nothing else needs to know.
Item {
    id: activity

    // Marks the item for the body's scan of its children.
    readonly property bool isActivity: true

    property string name
    property int priority: 0
    // Asks to be shown. The resting activity is always wanted.
    property bool wanted: false
    // Bottom corner radius while this activity is on screen.
    property real radius: 28
    // Fills the moving body instead of sitting centered at its implicit
    // size, so content can hug the pill's ends while it morphs.
    property bool fill: false
    // Drives the pill's size itself, frame by frame (the glance pager):
    // once the morph into it has settled, the window's springs follow its
    // implicit size directly instead of chasing it.
    property bool direct: false
    // Takes the keyboard while shown: the window asks for focus on demand
    // and holds it with a focus grab, like the launcher.
    property bool keyboard: false
    // The app is open on this island: `wanted`, unless the view tucks away
    // while still open (WebAppView behind the desktop's file dialog). Only
    // the activity's real closing turns it false.
    property bool opened: wanted
    // An app view the user may keep on screen while working in the windows
    // behind it (KeepOpen): kept open, a click outside no longer closes it.
    // Kept until the activity really closes (`opened` false).
    property bool canKeepOpen: false
    property bool keptOpen: false
    // Shown before since it opened: true when it comes back from under the
    // share picker or a desktop dialog, so a view skips its fresh-open reset.
    property bool shownBefore: false
    // A card over the scrim (the pairing card, the session countdown): the
    // deck stays as it is under it and comes back after it, its bubbles
    // tuck away and its layers close (IslaWindow, DeckFocus).
    property bool covers: false
    onOpenedChanged: {
        if (opened)
            return;
        keptOpen = false;
        shownBefore = false;
    }
    onShownChanged: if (!shown && opened)
        shownBefore = true
    // True on the one activity the island is showing.
    readonly property bool shown: (parent as ActivityStage)?.current === activity
    // Hidden, an activity still sits in the island body under the pill, so
    // it takes no press, wheel, drop, key or cursor until it is on screen
    // (a disabled subtree is skipped, its handlers included, and gives its
    // focus back on return). Hover still reaches a visible MouseArea or
    // HoverHandler under it: those keep their own `shown` gate. A view's
    // onShownChanged runs before this updates: a forceActiveFocus() there
    // lands once the view is enabled, so `activeFocus` reads false until
    // then; react to onActiveFocusChanged, never read it right after.
    enabled: shown

    // A click outside the island ended the focus grab of a keyboard
    // activity; it should close itself.
    signal dismissRequested

    x: fill ? 0 : Math.round(((parent ? parent.width : 0) - width) / 2)
    width: fill && parent ? parent.width : implicitWidth
    height: fill && parent ? parent.height : implicitHeight
}
