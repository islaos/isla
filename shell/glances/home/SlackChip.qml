// The pill's Slack count chip: accent, Slack glyph and count, bumping when the count rises.
import QtQuick
import qs.services.state
import qs.ui

// Slack's mentions and direct messages waiting, as an accent chip beside
// the clock. When the count goes up it bumps (scale 1, 1.22, 1 over
// 320 ms), so a new message or a missed huddle catches the eye.
Rectangle {
    id: chip

    readonly property int count: IslaState.slackUnread
    property int seen: count

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    width: chipRow.implicitWidth + 12
    height: 20
    radius: height / 2
    color: Theme.accent

    onCountChanged: {
        if (count > seen && !Theme.reducedMotion)
            bump.restart();
        seen = count;
    }

    SequentialAnimation {
        id: bump

        NumberAnimation {
            target: chip
            property: "scale"
            to: 1.22
            duration: 128
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.34, 1.56, 0.64, 1, 1, 1]
        }
        NumberAnimation {
            target: chip
            property: "scale"
            to: 1
            duration: 192
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.34, 1.56, 0.64, 1, 1, 1]
        }
    }

    Row {
        id: chipRow

        anchors.centerIn: parent
        spacing: 4

        Glyph {
            size: 12
            color: Theme.inkOnAccent
            text: Theme.glyph.slack
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: chip.count > 99 ? "99+" : chip.count
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: Theme.inkOnAccent
            renderType: Theme.textRendering
        }
    }
}
