// What the lock screen may show, written for it by the island: how many notifications wait in Pending and the weather line, never a notification's content.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.system
import "../system/wmo-codes.js" as Wmo
import "../i18n/fill.js" as Sentence

// isla-lock is a process of its own (shell/lock.qml) and asks the island
// nothing: it reads this file, $XDG_RUNTIME_DIR/isla-lock.json, and
// follows it through inotify (services/lock/LockFacts). The island
// rewrites it only when a fact changes: a notification kept or read, the
// weather's 20 minute refresh. {"hidden": 3, "weather": {"glyph": "...",
// "text": "20°, rain from 17:00"}}, weather null until it is known.
// The quickshell service deletes it as the island stops, a crash included
// (ExecStopPost, modules/lock), so the lock never shows an old count.
FileView {
    id: file

    readonly property var weather: Weather.ready ? {
        glyph: Weather.glyph,
        text: Weather.rainHour >= 0 ? Sentence.fill(qsTrId("island.lockFactsFile.rainFrom"), [Weather.temperatureLabel, Weather.hourLabel(Weather.rainHour)]) : Sentence.fill(qsTrId("island.lockFactsFile.text"), [Weather.temperatureLabel, Wmo.condition(Weather.code).toLowerCase()])
    } : null
    readonly property string facts: JSON.stringify({
        hidden: Pending.count,
        weather: weather
    })
    // The first facts arrive before the path is set: written from completion on.
    property bool started: false

    path: Quickshell.env("XDG_RUNTIME_DIR") + "/isla-lock.json" // i18n: not text
    printErrors: false
    onFactsChanged: if (started)
        setText(facts)
    Component.onCompleted: {
        started = true;
        setText(facts);
    }
}
