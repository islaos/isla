pragma ComponentBehavior: Bound

// The island's settings (gestures SPEC 8) as their groups, top to bottom: the Settings app's Island settings.
import QtQuick
import qs.services.demo
import qs.services.state
import qs.settings

// Every control writes through IslaState.setIslandPref, so state.json and
// every island follow at once. Each group reveals `delay` after `shown`,
// 20 to 40 ms apart. Keyboard: Tab walks the controls, arrows pick in a
// segmented control, Space flips a switch or chip. Edit (the glances'
// order) asks the host through editRequested.
Column {
    id: body

    property bool shown: false

    signal editRequested

    function set(key, value) {
        IslaState.setIslandPref(key, value);
    }

    spacing: 8
    AppearanceSection {
        shown: body.shown
        delay: 80
    }

    SizeSection {
        shown: body.shown
        delay: 100
    }

    SettingsCard {
        shown: body.shown
        delay: 120

        SettingRow {
            title: "On hover"
            sub: "Clicking always opens"

            Segmented {
                label: "On hover"
                options: [["none", "Nothing"], ["expand", "Expand"]]
                current: IslaState.hover
                onPicked: value => body.set("hover", value)
            }
        }
        // Game mode hides the pin and keeps the saved one; the switch
        // waits with it rather than write over it.
        SettingRow {
            title: "Pin expanded pill"
            sub: "Rest as the expanded pill, not the minimal one"

            Toggle {
                label: "Pin expanded pill"
                available: !IslaState.gameMode
                checked: IslaState.pinned
                onToggled: value => body.set("pinned", value)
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
        shown: body.shown
        delay: 160

        SettingRow {
            title: "Show workspaces on the island"
            sub: "Off: they only show for 1.2 s when switching"

            Toggle {
                label: "Show workspaces on the island"
                checked: IslaState.workspaces
                onToggled: value => body.set("workspaces", value)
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
                onToggled: value => body.set("wsNumber", value)
            }
        }
    }

    SettingsCard {
        shown: body.shown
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
                onPicked: value => body.set("idleDelay", value)
            }
        }
        SettingRow {
            title: "Glances on monitors"

            Segmented {
                label: "Glances on monitors"
                options: [["monitor", "Each its own"], ["sync", "Synced"]]
                current: IslaState.sync
                onPicked: value => body.set("sync", value)
            }
        }
    }

    SettingsCard {
        shown: body.shown
        delay: 240

        SettingRow {
            title: "Peek at the track on song change"
            sub: "The new song shows in the pill for 3 s"

            Toggle {
                label: "Peek at the track on song change"
                checked: IslaState.trackPeek
                onToggled: value => body.set("trackPeek", value)
            }
        }
        // Off, Isla's own Spotify neither polls nor shows: media keys and
        // the media card go to the MPRIS player (YouTube Music's page).
        SettingRow {
            title: "Spotify"
            sub: "Isla's Spotify app: the dock, the launcher, Super+S and Spotify Connect"

            Toggle {
                label: "Spotify"
                checked: IslaState.spotifyEnabled
                onToggled: value => body.set("spotifyEnabled", value)
            }
        }
        // Off, Slack keeps its own look; the pill count, banner replies and
        // huddles stay (SlackSources).
        SettingRow {
            title: "Slack in Isla's look"
            sub: "Off, Slack looks as it ships; counts, banners and huddles stay"

            Toggle {
                label: "Slack in Isla's look"
                checked: IslaState.slackRestyle
                onToggled: value => body.set("slackRestyle", value)
            }
        }
        SettingRow {
            title: "Reduced motion"
            sub: "No springs, slides or blur"

            Toggle {
                label: "Reduced motion"
                checked: IslaState.reducedMotion
                onToggled: value => body.set("reducedMotion", value)
            }
        }
    }

    SettingsCard {
        shown: body.shown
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
                onToggled: value => body.set("demoHidesMusic", value)
            }
        }
    }

    GlancesSection {
        shown: body.shown
        delay: 300
        onEditRequested: body.editRequested()
    }
}
