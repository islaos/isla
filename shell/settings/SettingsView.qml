pragma ComponentBehavior: Bound

// The "Island settings" activity: the island's settings (gestures SPEC 8) as one card.
import QtQuick
import QtQuick.Effects
import qs.notifications.screen
import qs.pill
import qs.services.state
import qs.settings.body
import qs.ui

// 420 wide, radius 34, padding 14 12 12, groups 8 apart (gestures mock
// `x_settings`): the head, then IslandSettingsBody, which the Settings
// app hosts too. At most 760 tall (the light-final mock) and never taller
// than the window allows, it scrolls, its last lines fading into the
// sheet while more is below. Keyboard: Tab walks the controls (the
// focused one scrolls into view), Esc closes.
Activity {
    id: view

    required property var deck
    required property string screenName

    // Opened from the panel or the Control center: the head's chevron goes
    // back there, in DeckPanel's words; opened from the pill, "" and no
    // chevron.
    property string backLabel: ""

    readonly property real contentHeight: 14 + column.implicitHeight + 12
    // Room in the island's window, under its shadow, in the island's
    // pixels (the window is at the interface size).
    readonly property real room: Window.height > 0 ? Window.height / Theme.ui - 48 : 800

    // Scrolls the focused control into view.
    function follow(item) {
        let up = item;
        while (up && up !== flick.contentItem)
            up = up.parent;
        if (!up)
            return;
        const top = item.mapToItem(flick.contentItem, 0, 0).y - 12;
        const bottom = top + item.height + 24;
        if (top < flick.contentY)
            flick.contentY = Math.max(0, top);
        else if (bottom > flick.contentY + flick.height)
            flick.contentY = Math.min(flick.contentHeight - flick.height, bottom - flick.height);
    }

    name: "settings"
    priority: 50
    wanted: deck.openView === "settings"
    keyboard: true
    radius: 34
    implicitWidth: 420
    implicitHeight: Math.min(contentHeight, room, 760)
    onDismissRequested: deck.close("outside")
    onShownChanged: {
        if (!shown)
            return;
        backLabel = deck.fromPanel ? deck.hub.backLabel : "";
        flick.contentY = 0;
        keys.forceActiveFocus();
    }

    Connections {
        target: view.Window.window

        function onActiveFocusItemChanged() {
            if (view.shown)
                view.follow(view.Window.window.activeFocusItem);
        }
    }

    // Takes the keys itself; Esc from a focused control bubbles here.
    Item {
        id: keys

        anchors.fill: parent
        Keys.onEscapePressed: view.deck.pressEscape()

        Flickable {
            id: flick

            anchors.fill: parent
            contentWidth: width
            contentHeight: view.contentHeight
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            clip: true
            // Scrolling, the content is masked to the island's rounded
            // shape, its last 56 px fading out while more is below
            // (light-final mock `.lt-capped`). At the screen's pixels: a
            // layer at its own size would blur the text under Theme.ui.
            layer.enabled: interactive
            layer.textureSize: Qt.size(Math.ceil(width * Theme.ui * Screen.devicePixelRatio), Math.ceil(height * Theme.ui * Screen.devicePixelRatio))
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: mask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }

            Column {
                id: column

                x: 12
                y: 14
                width: view.width - 24
                spacing: 8

                Reveal {
                    shown: view.shown
                    delay: 60
                    width: parent.width
                    height: 48
                    transformOrigin: Item.Left

                    ScreenHead {
                        width: parent.width
                        glyph: Theme.glyph.settings
                        title: "Island settings"
                        sub: "Applies to every monitor"
                        back: view.backLabel !== ""
                        backLabel: view.backLabel
                        onBackRequested: view.deck.close("card")
                    }
                }

                IslandSettingsBody {
                    width: parent.width
                    shown: view.shown
                    onEditRequested: view.deck.edit.enter()
                }
            }
        }

        // The mask above: an alpha mask (only its alpha counts), so
        // "white" here is no drawn color.
        Rectangle {
            id: mask

            readonly property bool more: flick.contentY + flick.height < flick.contentHeight - 1

            anchors.fill: parent
            radius: view.radius
            layer.enabled: true
            visible: false
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "white"
                }
                GradientStop {
                    position: 1 - 56 / Math.max(mask.height, 57)
                    color: "white"
                }
                GradientStop {
                    position: 1 - 6 / Math.max(mask.height, 57)
                    color: mask.more ? "transparent" : "white"
                }
            }
        }
    }
}
