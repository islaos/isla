// Hover expansion: 150 ms over Home shows the expanded form, 400 ms away rests it.
import QtQuick
import qs.services.state

Item {
    id: hover

    required property var idle

    Connections {
        target: hover.idle.deck

        // Only the pill wakes Home, not a bubble beside it.
        function onPillHoveredChanged() {
            if (IslaState.hover !== "expand")
                return;
            if (hover.idle.deck.pillHovered) {
                leave.stop();
                enter.restart();
            } else {
                enter.stop();
                leave.restart();
            }
        }

        // A view opened from the hover expansion closed with the pointer
        // away: the expansion rests too.
        function onClosed() {
            if (hover.idle.hoverWoke && !hover.idle.deck.pillHovered)
                leave.restart();
        }
    }

    Timer {
        id: enter

        interval: 150
        onTriggered: {
            const d = hover.idle.deck;
            if (d.busy || IslaState.pinned || d.currentKey !== "home" || hover.idle.flashBack !== "")
                return;
            hover.idle.endFlash();
            hover.idle.hoverWoke = true;
            d.home.set("expanded");
            d.say(qsTrId("pill.idleHover.expandedPill"));
        }
    }

    Timer {
        id: leave

        interval: 400
        onTriggered: {
            const d = hover.idle.deck;
            if (!hover.idle.hoverWoke || IslaState.pinned || d.busy || d.currentKey !== "home")
                return;
            hover.idle.hoverWoke = false;
            if (d.upper === "expanded")
                d.home.set("rest");
        }
    }
}
