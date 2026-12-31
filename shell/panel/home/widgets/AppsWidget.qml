pragma ComponentBehavior: Bound

// The apps widget: four marks (S), one row (Wide) or two (Large) of the hub's app buttons, the rest behind "+N".
import QtQuick
import qs.panel.hub
import qs.panel.hub.dock
import qs.services.island
import qs.services.state
import qs.ui
import qs.glances.parts

Item {
    id: widget

    property string size: "Wide" // i18n: not text
    property string screenName
    property var menu: null
    // The app the hub's keyboard focus is on, -1 for none.
    property int focusIndex: -1

    readonly property var apps: IslaState.hubAppList
    readonly property int cols: size === "Large" ? 5 : 9 // i18n: not text
    readonly property int room: size === "Large" ? 10 : 9 // i18n: not text
    readonly property var hidden: apps.length > room ? apps.slice(room - 1) : []
    readonly property var shown: hidden.length > 0 ? apps.slice(0, room - 1) : apps
    readonly property int count: size === "S" ? 0 : shown.length + (hidden.length > 0 ? 1 : 0)

    function open(app, button) {
        Flight.mark(app, "hub", button, screenName);
        app.openRequested(screenName);
    }

    function showRest(button) {
        menu?.showApps(hidden, button, screenName);
    }

    function activate(i) {
        if (i < shown.length)
            open(shown[i], buttons.itemAt(i));
        else
            showRest(more);
    }

    AppMarks {
        visible: widget.size === "S"
        anchors.fill: parent
        apps: widget.apps.slice(0, 4)
    }

    Grid {
        anchors.centerIn: parent
        visible: widget.size !== "S"
        columns: widget.cols
        columnSpacing: widget.size === "Large" ? 36 : 8 // i18n: not text
        rowSpacing: 24

        Repeater {
            id: buttons

            model: widget.size === "S" ? [] : widget.shown

            delegate: AppButton {
                id: button

                focused: widget.focusIndex === index
                onHoveredChanged: tips.track(button, hovered)
                onOpened: widget.open(modelData, button)
                onMenuRequested: (app, item) => {
                    tips.hide();
                    widget.menu?.showApp(app, item);
                }
            }
        }

        PillButton {
            id: more

            visible: widget.hidden.length > 0 && widget.size !== "S"
            width: 32
            height: 32
            bare: true
            text: "+" + widget.hidden.length
            label: qsTrId("panel.appsWidget.nMoreAppS", widget.hidden.length)
            onClicked: widget.showRest(more)

            HubRing {
                shown: widget.focusIndex === widget.shown.length
                cornerRadius: 16
            }
        }
    }

    HoverTip {
        id: tips
    }
}
