pragma Singleton

// The registry of every glance kind (GlanceDef), by name; each island's Deck composes its carousel from it.
import QtQuick
import Quickshell
import qs.glances.battery
import qs.glances.call
import qs.glances.home
import qs.glances.kit
import qs.glances.notification
import qs.glances.peek
import qs.glances.pending
import qs.glances.calendar
import qs.glances.focus
import qs.glances.timer
import qs.glances.media
import qs.glances.lyrics
import qs.glances.weather
import qs.glances.meeting
import qs.glances.vpn
import qs.glances.system
import qs.glances.tailscale
import qs.glances.nixos
import qs.glances.tools
import qs.glances.notes
import qs.glances.recorder
import qs.services.plugins.registry

// One GlanceDef per kind, global; adding a glance is one more line in
// `builtin`, and a carousel glance's name in IslaState.glanceNames too (its
// place for new and existing users). The Deck reads `available`,
// `liveRank` and the user's order to build each monitor's carousel. Typed
// QtObject because the linter loses `list<GlanceDef>` when it also lints
// GlanceDef.qml (as IslaState.apps).
Singleton {
    id: root

    readonly property var defs: Array.from(builtin).concat(PluginRegistry.glances)
    readonly property list<QtObject> builtin: [
        HomeGlance {},
        NotificationGlance {},
        PeekGlance {},
        PendingGlance {},
        CalendarGlance {},
        TimerGlance {},
        TimerDoneGlance {},
        MediaGlance {},
        LyricsGlance {},
        WeatherGlance {},
        VpnGlance {},
        TailscaleGlance {},
        FocusGlance {},
        FocusBlockGlance {},
        SystemGlance {},
        NixosGlance {},
        RecorderGlance {},
        RecordNoteGlance {},
        NotesGlance {},
        CallGlance {},
        RingGlance {},
        MeetingGlance {},
        ToolGlance {},
        BatteryGlance {},
        LowBatteryGlance {}
    ]

    function def(name): GlanceDef {
        for (const d of defs)
            if ((d as GlanceDef).name === name)
                return d as GlanceDef;
        return null;
    }
}
