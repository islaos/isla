pragma ComponentBehavior: Bound

// The picked monitor's highlight, one rectangle that travels to the box on the segmented spring.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: ring

    // The picked box, null before there is one.
    property Item box: null
    // False until the first box, so it starts there instead of sliding in.
    property bool ready: false

    x: travelX.value
    y: travelY.value
    width: travelW.value
    height: travelH.value
    radius: 8
    visible: box !== null
    color: Theme.accentTint
    border.width: 2
    border.color: Theme.accent

    onBoxChanged: if (box && !ready)
        Qt.callLater(() => ring.ready = true)

    component Travel: Spring {
        follow: !ring.ready
        response: 0.36
        dampingFraction: 0.8
        epsilon: 0.5
        window: ring.Window.window
    }

    Travel {
        id: travelX

        target: ring.box?.x ?? 0
    }
    Travel {
        id: travelY

        target: ring.box?.y ?? 0
    }
    Travel {
        id: travelW

        target: ring.box?.width ?? 0
    }
    Travel {
        id: travelH

        target: ring.box?.height ?? 0
    }
}
