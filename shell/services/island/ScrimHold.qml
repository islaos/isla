// A claim on the scrim: while `active`, monitor `screen` dims behind a card or overlay, and a click on the scrim emits `clicked` when `catches`.
import QtQuick

// Place one inside whatever owns the card (a service singleton or a
// view); it registers with Scrims while active and leaves on destruction,
// so a hold never outlives its owner.
QtObject {
    id: hold

    property bool active: false
    // The monitor's output name.
    property string screen: ""
    // A click on the scrim emits `clicked`; off when something else (a
    // focus grab the click ends) already answers that click.
    property bool catches: true

    signal clicked

    function sync() {
        if (active)
            Scrims.hold(hold);
        else
            Scrims.release(hold);
    }

    onActiveChanged: sync()
    Component.onCompleted: sync()
    Component.onDestruction: Scrims.release(hold)
}
