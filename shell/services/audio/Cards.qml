pragma Singleton

// The sound cards' profiles for the Settings app's Sound (pw-dump through isla-system, pw-cli), the rate the running output plays at, and PipeWire's forced sample rate (pw-metadata's clock.force-rate, for this session), read when the section opens.
import QtQuick
import Quickshell
import qs.services.core

// Quickshell's PipeWire service has no devices or profiles, so the
// section asks isla-system for the cards as it opens (refresh(),
// `audioCards`: the helper runs pw-dump and parses it off the GUI thread,
// PROTOCOL.md "Sound cards") and sets a profile with `pw-cli set-param
// <device> Profile`, which WirePlumber keeps. The sample rate is the
// settings metadata's clock.force-rate (0: automatic, PipeWire picks per
// stream); it lasts until PipeWire restarts. `rate` is the one a running
// output really plays at (its negotiated format in the same dump), 0
// while nothing plays. Writes and the metadata reads go through one queue
// in the order asked. The cards are read only while no write waits to
// run: a read asked meanwhile is skipped, as the last write reads them
// once its command has run. A read's answer is dropped when a write was
// asked after it, or when a later read's answer came first (the helper
// answers in any order), so it never puts an old value back. pw-dump and
// pw-cli can be stood in for (ISLA_PW_DUMP, read by the helper, and
// ISLA_PW_CLI: the sandbox's tools/audio/fake-pw-cards.sh), as the
// sandbox's PipeWire has no cards. Without isla-system the section says
// the cards are unavailable. Nothing runs while the section is closed.
Singleton {
    id: root

    readonly property string cliCommand: Quickshell.env("ISLA_PW_CLI") || "pw-cli" // i18n: not text
    readonly property string unavailable: qsTrId("audio.cards.soundCardsAreUnavailable")

    // [{ id, description, profiles: [{ index, description }], current }].
    property var cards: []
    property bool loaded: false
    // clock.force-rate (0 automatic), and the running output's rate.
    property int forceRate: 0
    property int rate: 0
    property string error: ""
    // Writes asked so far, and the last one whose command has run: the
    // cards are read only when the two match.
    property int writes: 0
    property int finished: 0
    // Reads asked so far, and the newest whose answer was taken.
    property int reads: 0
    property int taken: 0

    function refresh() {
        readDump();
        readRate();
    }

    function readDump() {
        if (finished !== writes)
            return;
        const at = writes;
        const seq = ++reads;
        if (!IslaSystem.available && IslaSystem.failed) {
            dumped(false, null);
            return;
        }
        IslaSystem.request("audioCards", {}, (ok, result) => {
            if (at !== root.writes || seq < root.taken)
                return;
            root.taken = seq;
            root.dumped(ok, result);
        });
    }

    function dumped(ok, result) {
        cards = ok ? result.cards : [];
        rate = ok ? result.rate : 0;
        if (!ok)
            error = unavailable;
        else if (error === unavailable)
            error = "";
        loaded = true;
    }

    // A write's command has run (both setters call this from its
    // completion): the cards again, unless another write was asked since
    // (its own completion reads them).
    function afterWrite(at) {
        finished = at;
        if (at === writes)
            readDump();
    }

    function readRate() {
        const at = writes;
        cmd.run("pw-metadata -n settings", [], (code, out) => { // i18n: not text
            if (at === root.writes)
                root.forceRate = root.forced(out);
        });
    }

    // clock.force-rate from `pw-metadata -n settings` lines ("update: id:0
    // key:'clock.force-rate' value:'48000' type:''"), 0 when unset.
    function forced(text) {
        const m = text.match(/key:'clock\.force-rate' value:'([^']*)'/);
        return m ? Number(m[1]) || 0 : 0;
    }

    function profileName(card) {
        return card.profiles.find(p => p.index === card.current)?.description ?? qsTrId("audio.cards.noProfile");
    }

    // "48 kHz", "44.1 kHz".
    function khz(r) {
        return (Math.round(r / 100) / 10) + " kHz"; // i18n: not text
    }

    function setProfile(card, index) {
        error = "";
        const at = ++writes;
        cards = cards.map(c => c.id === card.id ? Object.assign({}, c, {
                current: index
            }) : c);
        cmd.run("\"$1\" set-param \"$2\" Profile \"$3\"", [cliCommand, String(card.id), JSON.stringify({ // i18n: not text
                index: index,
                save: true
            })], code => { // i18n: not text
            if (code !== 0)
                root.error = qsTrId("audio.cards.pipewireDidNotTakeThat");
            root.afterWrite(at);
        });
    }

    function setRate(value) {
        const at = ++writes;
        forceRate = value;
        cmd.run("pw-metadata -n settings 0 clock.force-rate \"$1\"", [String(value)], () => root.afterWrite(at)); // i18n: not text
        readRate();
    }

    CommandQueue {
        id: cmd
    }
}
