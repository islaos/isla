// Location's last row: today's sunset on the left and sunrise on the right at the place in use, in tabular digits, or why there are none.
import QtQuick
import qs.services.state
import qs.services.system
import "../../../../services/display/sun.js" as Sun

// Computed locally (sun.js) for today at Weather's place, again when the
// place changes or the page opens on another day; no timer runs. The
// times use Qt's formatting, in 5 ch tabular boxes.
Item {
    id: row

    readonly property bool known: !isNaN(Weather.latitude) && !isNaN(Weather.longitude)
    readonly property var today: known ? Sun.times(new Date().setHours(12, 0, 0, 0), Weather.latitude, Weather.longitude) : null

    function time(ms) {
        return Qt.formatTime(new Date(ms), "HH:mm");
    }

    function line(key) {
        if (!today)
            return "Not known yet";
        if (today.polar)
            return today.polar === "day" ? "The sun stays up" : "The sun stays down";
        return time(today[key]);
    }

    width: parent ? parent.width : 0
    height: 52

    Accessible.role: Accessible.StaticText
    Accessible.name: "Sunset today " + line("sunset") + ", sunrise " + line("sunrise")

    Column {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Text {
            text: "Sunset today"
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            text: row.line("sunset")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Column {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Text {
            anchors.right: parent.right
            text: "Sunrise"
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            anchors.right: parent.right
            text: row.line("sunrise")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
