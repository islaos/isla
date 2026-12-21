// The lock card's main body: the clock with the date and weather, the media group while something plays, the password form and the footer, each revealing in turn.
import QtQuick
import qs.glances.parts
import qs.lock.countdown
import qs.services.lock

// Sections 16 apart (HANDOFF "Slice 14"); each reveals as an island card's
// do (HANDOFF "Motion": in 300 ms OutCubic from 0.96 after 80 ms, each
// next section 40 ms later; out 130 ms). A Section keeps its slot while
// hidden, so the card's height never steps as they come and go; the media
// group takes no room while nothing plays.
Column {
    id: form

    property bool shown: false
    // Restart or Shut down asked: the countdown takes the form's place.
    readonly property bool asking: LockPower.action !== ""

    spacing: 16

    Section {
        shown: form.shown
        delay: 80
        fromScale: 0.96

        ClockBlock {
            width: parent.width
        }
    }

    Section {
        visible: LockMedia.present
        shown: form.shown && LockMedia.present
        delay: 120
        fromScale: 0.96

        MediaGroup {
            width: parent.width
        }
    }

    Section {
        shown: form.shown
        delay: 160
        fromScale: 0.96

        implicitHeight: form.asking ? countdown.implicitHeight : password.implicitHeight

        PasswordForm {
            id: password

            width: parent.width
            active: form.shown && !form.asking
            away: form.asking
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

        LockFooter {
            width: parent.width
        }
    }
}
