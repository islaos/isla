pragma ComponentBehavior: Bound

// Home expanded: the user's modules (date, clock, media, next event, weather, workspaces, status) in their order, dot separated.
import QtQuick
import qs.glances.home.expanded
import qs.services.calendar
import qs.services.i18n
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
        return shown.length > 0 ? shown : ["clock"]; // i18n: not text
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

        // Today, short ("Tue, Oct 27" in English).
        //: A short date format: weekday, month, day.
        ModuleLabel {
            text: I18n.locale.toString(Clock.now, qsTr("ddd, MMM d"))
        }
    }

    Component {
        id: clockModule

        ClockText {}
    }

    Component {
        id: mediaModule

        MediaModule {}
    }

    Component {
        id: eventModule

        EventModule {}
    }

    Component {
        id: weatherModule

        WeatherModule {}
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
}
