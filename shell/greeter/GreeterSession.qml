// The greeter's session: a surface on every screen, and the sign-in's end: the card shrinks into the pill, then greetd launches the session.
import QtQuick
import Quickshell
import qs.services.greeter
import qs.services.state

// A right password (GreeterAuth.succeeded) plays the leaving motion on every
// screen (`leaving`, as the lock's unlock does), then launch() starts the
// user's session, which makes greetd end this process.
Scope {
    id: root

    readonly property int leaveMs: Theme.reducedMotion ? 140 : 420

    Variants {
        model: Quickshell.screens

        GreeterSurface {
            required property var modelData

            screen: modelData
        }
    }

    Connections {
        target: GreeterAuth

        function onSucceeded() {
            GreeterAuth.leaving = true;
            leave.restart();
        }
    }

    Timer {
        id: leave

        interval: root.leaveMs
        onTriggered: GreeterAuth.launch()
    }
}
