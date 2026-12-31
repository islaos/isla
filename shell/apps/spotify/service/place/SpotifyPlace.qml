pragma Singleton

// Where Spotify was left: the presentation and the browser's place, shared by every monitor's view and kept in a small state file.
import QtQuick
import Quickshell
import Quickshell.Io

// Spotify opens where it was left, on any monitor and after a restart:
// the presentation (player, browse or lyrics) and the browser's place
// (tab, filter, query, sorts, the page stack with each page's scroll and
// keyboard selection). Only that is kept, never rows or covers:
// `$XDG_STATE_HOME/isla/spotify-place.json` (`-mock` in mock mode).
//
// It does not restore:
// - after a deep link: an open that must show something else (a Spotify
//   link played over IPC opens the player) calls openOn() first;
// - a page Spotify says is gone (a deleted playlist): the browser falls
//   back to the page under it;
// - the shortcut sheet and the device drawer, which are passing: the view
//   reopens on the player under them;
// - while signed out, where setup wins.
//
// Each view saves with save(place) on every page change and when it
// closes, and on open puts back `place` unless it was the last to save
// (`serial` unchanged): then its own live state is already the place.
Singleton {
    id: store

    readonly property bool mock: Quickshell.env("ISLA_SPOTIFY_MOCK") === "1" // i18n: not text
    readonly property string path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + (mock ? "/isla/spotify-place-mock.json" : "/isla/spotify-place.json") // i18n: not text

    // { presentation, browse: Browser.place() } or null before the first save.
    property var place: null
    // Bumped by every save; a view compares it with the one it last saw.
    property int serial: 0
    // A deep link's presentation for the next open, "" for none, and when
    // it was asked (one asked while Spotify was already open expires).
    property string _target: ""
    property real _targetAt: 0

    // The next open, within 2 s, shows `presentation` instead of the saved place.
    function openOn(presentation) {
        _target = presentation;
        _targetAt = Date.now();
    }

    // The deep link's presentation, once; "" when the open restores.
    function takeTarget() {
        const t = Date.now() - _targetAt < 2000 ? _target : "";
        _target = "";
        return t;
    }

    // Returns the new serial, which the saving view keeps.
    function save(next) {
        place = next;
        serial++;
        writer.restart();
        return serial;
    }

    // Reads the file once: on `loaded`, or on completion when the blocking
    // load already finished before the handler was connected.
    function load() {
        if (_read)
            return;
        _read = true;
        try {
            const saved = JSON.parse(file.text());
            if (saved && typeof saved === "object" && saved.version === 1) {
                place = saved.place || null;
                serial++;
            }
        } catch (e) {
            place = null;
        }
    }

    property bool _read: false

    Component.onCompleted: load()

    // Saves land on disk at most every 800 ms.
    readonly property Timer writer: Timer {
        interval: 800
        onTriggered: store.file.setText(JSON.stringify({
            version: 1,
            place: store.place
        }))
    }

    readonly property FileView file: FileView {
        path: store.path
        printErrors: false
        atomicWrites: true
        blockLoading: true
        onLoaded: store.load()
    }
}
