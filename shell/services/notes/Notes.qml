pragma Singleton

// The scratchpad's one note: ~/.local/share/isla/notes.md, read only while something shows it, written atomically a moment after typing stops, and read again after an outside change unless it is being edited.
import QtQuick
import Quickshell
import Quickshell.Io

// Views that show the note call watch() and unwatch() (NotesWatch); with
// none, the file is closed: no watch, no timer, nothing in memory but the
// last text. `ready` turns true once the open file is read (a missing one
// reads as an empty note), and the editor takes keys only then, so a key
// pressed before the read can never replace the file with itself. A file
// that cannot be read (permission, a directory) leaves `ready` false and
// says so in `error`. edit() keeps the editor's text as a draft and saves
// it 400 ms after the last key, at once when the editor lets go of the
// keyboard or the last view goes, and synchronously when the island
// stops. A save that fails keeps the draft (`dirty`) and says so; the
// next key or blur tries again. An outside change (another editor, a
// sync) while the editor holds the keyboard or a draft waits: the typing
// is never replaced under the cursor. Once the editor lets go its draft
// is saved first and the file read again, so the last writer wins.
// FileView makes a missing folder itself on the first save.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/isla"
    readonly property string file: dir + "/notes.md"
    // The note as last read, saved, or typed.
    property string text: ""
    // The open file was read: the editor may take keys.
    property bool ready: false
    // What went wrong reading or saving, for the card; "" when nothing.
    property string error: ""
    property int watchers: 0
    // The editor holds the keyboard.
    property bool editing: false
    property string draft: ""
    property bool dirty: false
    property bool writing: false
    property bool changedOutside: false
    // Its first line with text, for the pill and the hub.
    readonly property string firstLine: (text.split("\n").find(l => l.trim() !== "") ?? "").trim()

    // The text changed from outside: the editor takes it.
    signal reloaded

    function watch() {
        watchers++;
    }

    function unwatch() {
        watchers = Math.max(0, watchers - 1);
        if (watchers === 0)
            flush();
    }

    function edit(value) {
        if (!ready || value === (dirty ? draft : text))
            return;
        draft = value;
        text = value;
        dirty = true;
        save.restart();
    }

    // FileView writes a temporary file and renames it over the note
    // (QSaveFile). A failure there reports nothing: `saved` arrives even
    // when the commit did not land (a full disk at the rename), so a save
    // that was lost at that last step shows as saved. A FileView limit,
    // left as is.
    function flush() {
        save.stop();
        if (!dirty || writing)
            return;
        dirty = false;
        writing = true;
        view.setText(draft);
    }

    function setEditing(on) {
        editing = on;
        if (on)
            return;
        flush();
        if (changedOutside && !writing && !dirty) {
            changedOutside = false;
            view.reload();
        }
    }

    // A save that did not land: the draft stays, and says so.
    function failed(why) {
        writing = false;
        dirty = true;
        error = "Could not save the note (" + why + "). It stays here until a save works.";
    }

    // The island stopping with a draft or a save still running: written
    // now, and synchronously (FileView writes on a thread otherwise,
    // which may not finish before the island is gone; IdleSettings).
    Component.onDestruction: {
        if (!dirty && !writing)
            return;
        save.stop();
        view.blockWrites = true;
        view.setText(draft);
    }

    FileView {
        id: view

        path: root.watchers > 0 || root.writing || root.dirty ? root.file : ""
        watchChanges: true
        atomicWrites: true
        printErrors: false
        onPathChanged: {
            root.ready = false;
            if (!root.dirty)
                root.error = "";
        }
        // The text first, then `ready`: an editor waiting on `ready` takes
        // the file's text and puts its cursor at the end in one step.
        onLoaded: {
            root.error = "";
            const t = view.text();
            const changed = !root.dirty && t !== root.text;
            if (changed)
                root.text = t;
            if (root.ready && changed)
                root.reloaded();
            root.ready = true;
        }
        // Only a missing file is an empty note (a first run, or the file
        // was removed); any other error keeps the editor read only.
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound) {
                root.ready = false;
                root.error = "Could not read " + root.file + " (" + FileViewError.toString(error) + "). Check the file, then open the Scratchpad again.";
                return;
            }
            root.error = "";
            const changed = !root.dirty && !root.writing && root.text !== "";
            if (changed)
                root.text = "";
            if (root.ready && changed)
                root.reloaded();
            root.ready = true;
        }
        onSaved: {
            root.writing = false;
            if (!root.dirty)
                root.error = "";
            if (root.dirty)
                root.flush();
            else if (root.changedOutside && !root.editing) {
                root.changedOutside = false;
                view.reload();
            }
        }
        onSaveFailed: error => root.failed(FileViewError.toString(error))
        onFileChanged: {
            if (root.editing || root.dirty || root.writing)
                root.changedOutside = true;
            else
                view.reload();
        }
    }

    Timer {
        id: save

        interval: 400
        onTriggered: root.flush()
    }
}
