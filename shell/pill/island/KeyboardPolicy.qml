// Who wants the keyboard on one island: its activity, the deck, or the hovered resting pill.
import QtQuick

// Keyboard rules of IslaWindow, kept apart so the window stays a layout.
QtObject {
    id: policy

    required property var current
    required property var pager
    required property var cardView
    required property var deck
    required property Item keys
    required property var keepOpen

    // While a keyboard activity (the launcher) is open the keyboard belongs
    // to it; the deck's own layers (menu card, bubble card, edit mode) take
    // it the same way.
    readonly property bool wantsKeyboard: (current !== null && current.keyboard) || deck.wantsKeyboard
    // The resting pill hovered takes the keys on demand (Enter, Space, `/`).
    readonly property bool restKeys: deck.pillHovered && current === pager && deck.openView === "" && !deck.wantsKeyboard
    // An app kept open drops the grab: a click outside reaches the window
    // behind and leaves the app up. A deck layer over it still takes it.
    readonly property bool keptOpen: current !== null && current.keptOpen
    readonly property bool grabWanted: (wantsKeyboard && (!keptOpen || deck.wantsKeyboard)) || restKeys

    // A glance card takes the keys itself (its hub navigation).
    onCurrentChanged: if (current === cardView)
        keys.forceActiveFocus()
    onRestKeysChanged: if (restKeys)
        keys.forceActiveFocus()
    // At rest for a whole turn (not the launcher replacing a kept app): the
    // next open is a normal one, with no reopen step. A monitor that went
    // meanwhile has taken this island with it.
    onWantsKeyboardChanged: if (!wantsKeyboard)
        Qt.callLater(() => {
            if (policy && !policy.wantsKeyboard)
                keepOpen.rested = false;
        })
}
