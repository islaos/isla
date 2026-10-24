pragma ComponentBehavior: Bound

// The Settings app's About: the NixOS generation, the date of the nixpkgs the system was built from, Hyprland, Isla, Quickshell and the GPU driver, read once each time it opens.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.control
import qs.control.display
import qs.control.parts
import qs.control.states
import qs.services.state
import "about.js" as About

// HANDOFF "Slice 15", About. facts.sh reads everything in one run when
// the section opens (nothing polls); until it answers, the loading bar.
// Rows only inform. No keyboard stops.
ControlPage {
    id: page

    property var rows: []

    onShownChanged: if (shown)
        facts.running = true

    Process {
        id: facts

        command: ["sh", Quickshell.shellPath("apps/settings/pages/about/facts.sh"), Quickshell.shellPath("")]
        stdout: StdioCollector {
            onStreamFinished: page.rows = About.rows(About.read(text), Date.now(), d => Qt.formatDate(d, Qt.locale().dateFormat(Locale.ShortFormat)))
        }
    }

    Group {
        shown: page.shown
        delay: 80

        LoadingBar {
            x: 12
            width: parent.width - 24
            visible: page.rows.length === 0
            label: "Reading the versions"
        }

        Repeater {
            model: page.rows

            delegate: InfoRow {
                required property var modelData

                title: modelData.title
                sub: modelData.sub
            }
        }
    }
}
