pragma ComponentBehavior: Bound

// The "Island settings" activity: the island's settings (gestures SPEC 8) as one card.
import QtQuick
import QtQuick.Effects
import qs.notifications.screen
import qs.pill
import qs.services.demo
import qs.services.state
import qs.ui

// 420 wide, radius 34, padding 14 12 12, groups 8 apart (gestures mock
// `x_settings`). Every control writes through IslaState.setIslandPref, so
// state.json and every island follow at once. At most 760 tall (the
// light-final mock) and never taller than the window allows, it scrolls,
// its last lines fading into the sheet while more is below. Keyboard: Tab
// walks the controls (the focused one scrolls into view), arrows pick in a
// segmented control, Space flips a switch or chip, Esc closes.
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

    function set(key, value) {
        IslaState.setIslandPref(key, value);
    }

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

                AppearanceSection {
                    shown: view.shown
                    delay: 80
                }

                SizeSection {
                    shown: view.shown
                    delay: 100
                }

                SettingsCard {
                    shown: view.shown
                    delay: 120

                    SettingRow {
                        title: "On hover"
                        sub: "Clicking always opens"

                        Segmented {
                            label: "On hover"
                            options: [["none", "Nothing"], ["expand", "Expand"]]
                            current: IslaState.hover
                            onPicked: value => view.set("hover", value)
                        }
                    }
                    SettingRow {
                        stacked: true
                        title: "Expanded pill shows"
                        sub: "In the chosen order. Shows on hover (if on) and while pinned"

                        ModuleChips {
                            width: parent.width
                        }
                    }
                }

                SettingsCard {
                    shown: view.shown
                    delay: 160

                    SettingRow {
                        title: "Show workspaces on the island"
                        sub: "Off: they only show for 1.2 s when switching"

                        Toggle {
                            label: "Show workspaces on the island"
                            checked: IslaState.workspaces
                            onToggled: value => view.set("workspaces", value)
                        }
                    }
                    SettingRow {
                        indent: true
                        off: !IslaState.workspaces
                        title: "Only the number on the minimal pill"
                        sub: "Instead of the full strip"

                        Toggle {
                            label: "Only the number on the minimal pill"
                            available: IslaState.workspaces
                            checked: IslaState.wsNumber
                            onToggled: value => view.set("wsNumber", value)
                        }
                    }
                }

                SettingsCard {
                    shown: view.shown
                    delay: 200

                    // Five choices leave the text no room beside them at
                    // larger text sizes: under it, as the size rows.
                    SettingRow {
                        stacked: true
                        title: "Return to rest after"
                        sub: "With no input and the pointer off the island"

                        Segmented {
                            label: "Return to rest after"
                            options: [[5000, "5 s"], [8000, "8 s"], [15000, "15 s"], [30000, "30 s"], [0, "Never"]]
                            current: IslaState.idleDelay
                            onPicked: value => view.set("idleDelay", value)
                        }
                    }
                    SettingRow {
                        title: "Glances on monitors"

                        Segmented {
                            label: "Glances on monitors"
                            options: [["monitor", "Each its own"], ["sync", "Synced"]]
                            current: IslaState.sync
                            onPicked: value => view.set("sync", value)
                        }
                    }
                }

                SettingsCard {
                    shown: view.shown
                    delay: 240

                    SettingRow {
                        title: "Peek at the track on song change"
                        sub: "The new song shows in the pill for 3 s"

                        Toggle {
                            label: "Peek at the track on song change"
                            checked: IslaState.trackPeek
                            onToggled: value => view.set("trackPeek", value)
                        }
                    }
                    SettingRow {
                        title: "Reduced motion"
                        sub: "No springs, slides or blur"

                        Toggle {
                            label: "Reduced motion"
                            checked: IslaState.reducedMotion
                            onToggled: value => view.set("reducedMotion", value)
                        }
                    }
                }

                SettingsCard {
                    shown: view.shown
                    delay: 260

                    SettingRow {
                        title: "Demo mode"
                        sub: "Hides messages, names, events and file names for screen recordings. Super+Alt+P"

                        Toggle {
                            label: "Demo mode"
                            checked: Demo.active
                            onToggled: value => Demo.set(value)
                        }
                    }
                    SettingRow {
                        indent: true
                        title: "Hide music too"
                        sub: "The song, its cover and lyrics, in demo mode"

                        Toggle {
                            label: "Hide music too"
                            checked: IslaState.demoHidesMusic
                            onToggled: value => view.set("demoHidesMusic", value)
                        }
                    }
                }

                GlancesSection {
                    shown: view.shown
                    delay: 300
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
