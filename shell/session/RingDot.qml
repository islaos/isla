// A round end of the countdown ring's run.
import QtQuick
import qs.services.state

// A round end of the run: a stroke-wide (4 px) dot at the top of the
// 72 px ring.
Rectangle {
    x: (72 - 4) / 2
    width: 4
    height: 4
    radius: 2
    color: Theme.accent
}
