pragma Singleton

// The sound cards' profiles for the Settings app's Sound (pw-dump, pw-cli), the rate the running output plays at, and PipeWire's forced sample rate (pw-metadata's clock.force-rate, for this session), read when the section opens.
import QtQuick
import Quickshell
import qs.services.core
import "cards.js" as Words

// Quickshell's PipeWire service has no devices or profiles, so the
// section reads pw-dump once as it opens (refresh()) and sets a profile
// with `pw-cli set-param <device> Profile`, which WirePlumber keeps. The
// sample rate is the settings metadata's clock.force-rate (0: automatic,
// PipeWire picks per stream); it lasts until PipeWire restarts. `rate` is
// the one a running output really plays at (its negotiated format in the
// same dump), 0 while nothing plays. Reads and writes go through one
// queue in the order asked, so a pick made during the opening read waits
// for it; a read's answer is dropped when a write was asked after it
// (another read follows that write), so it never puts an old value back.
// pw-dump and pw-cli can be stood in for (ISLA_PW_DUMP, ISLA_PW_CLI: the
// sandbox's tools/audio/fake-pw-cards.sh), as the sandbox's PipeWire has
// no cards. Nothing runs while the section is closed.
Singleton {
    id: root

    readonly property string dumpCommand: Quickshell.env("ISLA_PW_DUMP") || "pw-dump"
    readonly property string cliCommand: Quickshell.env("ISLA_PW_CLI") || "pw-cli"

    // [{ id, description, profiles: [{ index, description }], current }].
    property var cards: []
    property bool loaded: false
    // clock.force-rate (0 automatic), and the running output's rate.
    property int forceRate: 0
    property int rate: 0
    property string error: ""
    // Writes asked so far: a read started before the last one is stale.
    property int writes: 0

    function refresh() {
        readDump();
        readRate();
    }

    function readDump() {
        const at = writes;
        cmd.run("\"$1\"", [dumpCommand], (code, out) => {
            if (at !== root.writes)
                return;
            root.cards = Words.parse(out);
            root.rate = Words.runningRate(out);
            root.loaded = true;
        });
    }

    function readRate() {
        const at = writes;
        cmd.run("pw-metadata -n settings", [], (code, out) => {
            if (at === root.writes)
                root.forceRate = Words.rates(out).force;
        });
    }

    function profileName(card) {
        return Words.profileName(card);
    }

    function khz(r) {
        return Words.khz(r);
    }

    function setProfile(card, index) {
        error = "";
        writes++;
        cards = cards.map(c => c.id === card.id ? Object.assign({}, c, { current: index }) : c);
        cmd.run("\"$1\" set-param \"$2\" Profile \"$3\"", [cliCommand, String(card.id), JSON.stringify({ index: index, save: true })], code => {
            if (code !== 0)
                root.error = "PipeWire did not take that profile.";
        });
        readDump();
    }

    function setRate(value) {
        writes++;
        forceRate = value;
        cmd.run("pw-metadata -n settings 0 clock.force-rate \"$1\"", [String(value)]);
        readRate();
        readDump();
    }

    CommandQueue {
        id: cmd
    }
}
