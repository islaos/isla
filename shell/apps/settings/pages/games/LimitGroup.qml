pragma ComponentBehavior: Bound

// The Games page's Frame rate limit: one limit for every Steam game, and the frame pacing under it.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.games
import qs.services.state
import qs.settings
import "games.js" as Rules

// Two keyboard stops (`focusAt`): the limit (Left and Right step it, Enter
// types a Custom rate) and the pacing (Left and Right move it). A change
// goes straight to Games.set; `leave` hands the keys back to the page.
Group {
    id: group

    property var settings
    property int focusAt: -1

    signal leave

    function edit() {
        limit.edit();
    }

    function adjust(i, dir) {
        if (i === 0)
            limit.step(dir);
        else
            pacing.move(dir);
        return true;
    }

    InfoRow {
        glyph: Theme.glyph.gamepad
        title: qsTr("Frame rate limit")
        sub: qsTr("Every game launched from Steam, unless it has an exception")
    }

    LimitChoice {
        id: limit

        x: 48
        width: parent.width - 60
        bottomPadding: 12
        none: qsTr("Off")
        value: group.settings.limit
        focused: group.focusAt === 0
        onPicked: l => Games.set(Rules.withLimit(group.settings, l))
        onLeave: group.leave()
    }

    InfoRow {
        indent: true
        title: qsTr("Frame pacing")
        sub: group.settings.method === "early" ? qsTr("Steadier frame times, a little more input delay") : qsTr("Less input delay, frame times vary a little more")

        Segmented {
            id: pacing

            label: qsTr("Frame pacing")
            options: [["early", qsTr("Smooth")], ["late", qsTr("Low latency")]]
            current: group.settings.method
            available: group.settings.limit > 0 || group.settings.exceptions.some(e => e.limit > 0)
            focused: group.focusAt === 1
            onPicked: value => Games.set(Rules.withMethod(group.settings, value))
        }
    }
}
