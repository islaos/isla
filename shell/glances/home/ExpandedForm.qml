pragma ComponentBehavior: Bound

// Home expanded: the user's modules (date, clock, media, next event, weather, workspaces, status) in their order, dot separated.
import QtQuick
import qs.services.calendar
import qs.services.state
import qs.services.system
import qs.ui

// IslaState.expandWith in order (gestures SPEC 2.1), 10 px apart with 3 px
// dot separators, padding 0 16; each module is glyphs and text 6 px apart
// (the mock's `.f-mod`). A module with nothing to show is skipped: media
// while no player is up, the event while Calendar.next is null, the weather
// until it loads. With nothing left the clock stands alone.
Item {
    id: form

    property var monitor: null

    readonly property var modules: {
        const shown = IslaState.expandWith.filter(m => form.has(m));
        return shown.length > 0 ? shown : ["clock"];
    }

    implicitWidth: content.implicitWidth
    implicitHeight: 32
    width: implicitWidth
    height: implicitHeight

    function has(name) {
        switch (name) {
        case "date":
        case "clock":
        case "workspaces":
        case "status":
            return true;
        case "media":
            return Media.active;
        case "event":
            return Calendar.next !== null;
        case "weather":
            return Weather.ready;
        }
        return false;
    }

    Row {
        id: content

        anchors.verticalCenter: parent.verticalCenter
        leftPadding: 16
        rightPadding: 16
        spacing: 10

        Repeater {
            model: form.modules

            delegate: Row {
                id: slot

                required property string modelData
                required property int index

                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                spacing: 10

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: slot.index > 0
                    width: 3
                    height: 3
                    radius: 1.5
                    color: Theme.inkFaint
                }

                Loader {
                    anchors.verticalCenter: parent.verticalCenter
                    sourceComponent: ({
                            date: dateModule,
                            clock: clockModule,
                            media: mediaModule,
                            event: eventModule,
                            weather: weatherModule,
                            workspaces: workspacesModule,
                            status: statusModule
                        })[slot.modelData] ?? null
                }
            }
        }
    }

    Component {
        id: dateModule

        Label {
            text: Clock.shortDate
        }
    }

    Component {
        id: clockModule

        ClockText {}
    }

    Component {
        id: mediaModule

        Row {
            spacing: 6

            Artwork {
                anchors.verticalCenter: parent.verticalCenter
                size: 20
                source: Media.art
            }
            Label {
                text: Media.title
                bold: true
            }
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: wave.implicitWidth + 2
                height: wave.implicitHeight

                Waveform {
                    id: wave

                    anchors.right: parent.right
                    playing: Media.playing
                }
            }
        }
    }

    Component {
        id: eventModule

        Row {
            id: eventRow

            readonly property var next: Calendar.next

            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.accent
                text: String.fromCodePoint(0xF00F6)
            }
            Label {
                text: eventRow.next ? Qt.formatTime(eventRow.next.start, "HH:mm") : ""
                bold: true
                color: Theme.accent
                font.features: { "tnum": 1 }
            }
            Label {
                text: eventRow.next ? eventRow.next.title : ""
            }
        }
    }

    Component {
        id: weatherModule

        Row {
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.glyph
            }
            Label {
                text: Weather.temperatureLabel
                bold: true
            }
        }
    }

    Component {
        id: workspacesModule

        WorkspaceStrip {
            monitor: form.monitor
        }
    }

    Component {
        id: statusModule

        StatusGlyphs {}
    }

    // A module's text: 14 px, elided at 150.
    component Label: Text {
        property bool bold: false

        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        width: Math.min(150, implicitWidth)
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: bold ? Font.Bold : Font.Normal
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
