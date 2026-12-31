pragma ComponentBehavior: Bound

// What `nordvpn status` and `nordvpn countries` say: the connection state, country, city, server, address, traffic and uptime, and the country list the card picks from.
import QtQuick
import ".."
import Quickshell
import "../nordvpn.js" as Nord

Scope {
    id: root

    // The CLI to run (NordVpn's `cli`).
    required property string cli
    // A connect or disconnect is running: a status read now would be stale.
    property bool working: false

    // "off", "connecting", "on" or "disconnecting".
    property string state: "off" // i18n: not text
    property string country: ""
    property string city: ""
    property string server: ""
    property string hostname: ""
    property string ip: ""
    property string countryId: ""
    property string target: ""
    property real since: 0
    property string received: ""
    property string sent: ""
    property var countries: []

    // A connect to `id` ("" the fastest server) was just asked.
    function connecting(id) {
        apply(Nord.status(""));
        state = "connecting";
        target = countryId = id;
    }

    function disconnecting() {
        state = "disconnecting";
        target = countryId = "";
    }

    function bump() {
        gate.bump();
    }

    function refresh() {
        if (gate.take(statusProc.running))
            statusProc.start(["status"]);
    }

    function statusDone(out) {
        if (gate.current && !working)
            apply(Nord.status(out));
        if (gate.repeat())
            refresh();
    }

    function apply(s) {
        state = s.state;
        country = s.country;
        city = s.city;
        server = s.server;
        hostname = s.hostname;
        ip = s.ip;
        received = s.received;
        sent = s.sent;
        countryId = s.state === "on" ? idOf(s.country) : s.state === "connecting" ? target : "";
        if (s.state !== "connecting")
            target = "";
        const start = s.state === "on" ? Date.now() - s.uptime * 1000 : 0;
        since = start && since && Math.abs(start - since) < 5000 ? since : start;
    }

    function idOf(display) {
        const id = String(display).replace(/ /g, "_");
        const hit = countries.find(c => c.id.toLowerCase() === id.toLowerCase());
        return hit ? hit.id : id;
    }

    function loadCountries() {
        if (!countriesProc.running)
            countriesProc.start(["countries"]);
    }

    function countriesDone(out, code) {
        if (code !== 0)
            return;
        countries = Nord.countries(out);
        if (state === "on")
            countryId = idOf(country);
    }

    PollGate {
        id: gate
    }

    CliProcess {
        id: statusProc

        cli: root.cli
        onDone: out => root.statusDone(out)
    }

    CliProcess {
        id: countriesProc

        cli: root.cli
        onDone: (out, code) => root.countriesDone(out, code)
    }
}
