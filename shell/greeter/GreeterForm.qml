// The greeter card's body: the clock, who signs in, the password form or the account list, and the footer, each revealing in turn.
import QtQuick
import qs.glances.parts
import qs.lock.countdown
import qs.lock.form
import qs.services.greeter
import qs.services.lock
import qs.services.state

// The lock form's rhythm (sections 16 apart, in 300 ms from 0.96 after 80
// ms, 40 ms apart); the same PasswordForm on GreeterAuth. The account list
// takes the form's place (the mock's slot), the two crossing in 180 ms.
// Esc closes the list, else returns to the field.
Column {
    id: form

    property bool shown: false
    readonly property bool picking: GreeterUsers.picking
    // Restart or Shut down asked: the countdown takes the form's place.
    readonly property bool asking: LockPower.action !== ""

    signal powerRequested(Item button)

    spacing: 16
    Keys.onEscapePressed: {
        GreeterUsers.picking = false;
        password.focusInput();
    }

    Section {
        shown: form.shown
        delay: 80
        fromScale: 0.96

        ClockBlock {
            width: parent.width
            weather: false
        }
    }

    Section {
        shown: form.shown
        delay: 120
        fromScale: 0.96

        GreeterWho {
            width: parent.width
        }
    }

    Section {
        id: slot

        shown: form.shown
        delay: 160
        fromScale: 0.96
        implicitHeight: form.asking ? countdown.implicitHeight : form.picking ? picker.implicitHeight : password.implicitHeight

        Behavior on implicitHeight {
            enabled: !Theme.reducedMotion && form.shown

            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        PasswordForm {
            id: password

            width: parent.width
            active: form.shown && !form.picking && !form.asking
            auth: GreeterAuth
            actionLabel: qsTrId("greeter.greeterForm.signIn")
            busyText: qsTrId("greeter.greeterForm.signingIn")
            spin: true
            away: form.picking || form.asking
        }

        GreeterPicker {
            id: picker

            width: parent.width
            opacity: form.picking && !form.asking ? 1 : 0
            visible: opacity > 0
            enabled: form.picking && !form.asking
            onPicked: id => {
                GreeterAuth.switchTo(id);
                password.focusInput();
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }
        }

        LockCountdown {
            id: countdown

            width: parent.width
            shown: form.shown && form.asking
            asking: form.asking
        }
    }

    Section {
        shown: form.shown
        delay: 200
        fromScale: 0.96

        GreeterFooter {
            width: parent.width
            onPowerRequested: button => form.powerRequested(button)
        }
    }
}
