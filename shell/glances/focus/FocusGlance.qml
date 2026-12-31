// The Focus glance: the block's state in the pill and a bubble (until 18:00, paused, off), the card with Unlock and its wait, its quick actions.
import QtQuick
import qs.glances.kit
import qs.services.focus
import qs.services.state
import "actions.js" as Actions

// Shown wherever Isla's Focus runs (modules.isla.focus: status.json is
// there). A static glance; a pause is a live activity, so its countdown
// comes to the front of the carousel until the block is back.
GlanceDef {
    name: "focus" // i18n: not text
    label: qsTrId("glances.focusGlance.focus")
    glyph: Theme.glyph.focus
    available: Focus.installed
    liveRank: Focus.paused || FocusUnlock.running ? 5 : 0
    busyGuard: FocusUnlock.running
    row: Component {
        FocusRow {}
    }
    mini: Component {
        FocusMini {}
    }
    card: Component {
        FocusCard {}
    }
    sizes: ["S", "Wide"] // i18n: not text
    widget: Component {
        FocusWidget {}
    }

    function menuHead(entry) {
        return Actions.head(Focus, FocusUnlock, Theme.glyph);
    }

    function actions(entry) {
        return Actions.rows(Focus, FocusUnlock, Theme.glyph, deck => SettingsApp.open(deck.screenName, "focus")); // i18n: not text
    }
}
