pragma ComponentBehavior: Bound

// The Settings app's About: the NixOS generation, the date of the nixpkgs the system was built from, Hyprland, Isla, Quickshell and the GPU driver, read once each time it opens.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.control
import qs.control.display
import qs.control.parts
import qs.control.states
import qs.services.clipboard
import qs.services.i18n
import qs.services.state
import "about.js" as About

// HANDOFF "Slice 15", About. facts.sh reads everything in one run when
// the section opens (nothing polls); until it answers, the loading bar.
// Rows only inform. No keyboard stops.
ControlPage {
    id: page

    // What facts.sh found, null until it answers.
    property var found: null
    readonly property var rows: found ? About.rows(found, Date.now(), d => I18n.locale.toString(d, I18n.locale.dateFormat(Locale.ShortFormat))) : []
    property bool failed: false

    // The versions as text, one "Title: line" each, for a bug report.
    function asText() {
        return rows.map(r => r.title + ": " + r.sub).join("\n"); // i18n: not text
    }

    function reload() {
        failed = false;
        found = null;
        facts.running = true;
    }

    onShownChanged: if (shown)
        reload()

    Process {
        id: facts

        command: ["sh", Quickshell.shellPath("apps/settings/pages/about/facts.sh"), Quickshell.shellPath("")]
        onExited: code => page.failed = code !== 0
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "")
                page.found = About.read(text)
            else
                page.failed = true
        }
    }

    Group {
        shown: page.shown
        delay: 80

        Item {
            width: parent.width
            height: 32

            Text {
                x: 12
                height: 32
                verticalAlignment: Text.AlignVCenter
                text: qsTrId("settings.aboutPage.versions")
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: Theme.inkDim
                renderType: Theme.textRendering
            }

            PillButton {
                anchors.right: parent.right
                anchors.rightMargin: 4
                visible: page.rows.length > 0
                small: true
                glyph: Theme.glyph.copy
                text: qsTrId("settings.aboutPage.copyAll")
                onClicked: Clipboard.copyText(page.asText(), () => page.view.toast(qsTrId("settings.aboutPage.versionsCopied")))
            }
        }

        LoadingBar {
            x: 12
            width: parent.width - 24
            visible: page.rows.length === 0 && !page.failed
            label: qsTrId("settings.aboutPage.readingTheVersions")
        }

        RetryLine {
            x: 12
            width: parent.width - 24
            text: page.failed && page.rows.length === 0 ? qsTrId("settings.aboutPage.theVersionsDidNotLoad") : ""
            onRetried: page.reload()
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
