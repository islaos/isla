pragma ComponentBehavior: Bound

// A web app's injected CSS and JS: its partial files, read in order, watched and joined.
import QtQuick
import Quickshell
import Quickshell.Io

// An app's style and behavior as partial files under `dir` (css/*.css and
// js/*.js, relative to the shell), read in the order listed and joined into
// the one stylesheet and the one script the page gets. A name starting with
// "/" is relative to the shell instead, for partials the apps share
// ("/apps/web/js/zoom.js"), and a file:// URL is that file (a plugin's).
// Either stays "" until all of its files are
// read, so a page never gets half of it. A changed file is read again and
// applies live (WebApp.restyle, WebApp.rerunBehavior).
//
// The JS partials are the statements of one function: the script wraps them
// in an arrow function run at once, so they share its scope (constants and
// helpers declared by an earlier partial) and every run starts afresh.
Scope {
    id: root

    property string dir
    property list<string> styles
    property list<string> scripts

    readonly property bool loaded: complete(styleFiles) && complete(scriptFiles)
    readonly property string stylesheet: complete(styleFiles) ? texts(styleFiles).join("\n") : ""
    readonly property string behavior: complete(scriptFiles) ? `(() => {\n${texts(scriptFiles).join("\n")}\n})();\n` : ""

    function files(instantiator) {
        const out = [];
        for (let i = 0; i < instantiator.count; i++)
            out.push(instantiator.objectAt(i));
        return out;
    }

    function complete(instantiator) {
        return instantiator.count === instantiator.model.length && files(instantiator).every(file => file !== null && file.loaded);
    }

    function texts(instantiator) {
        return files(instantiator).map(file => file.text());
    }

    function pathOf(name) {
        if (name.startsWith("file://"))
            return decodeURIComponent(name.slice(7));
        return Quickshell.shellPath(name.startsWith("/") ? name.slice(1) : dir + "/" + name);
    }

    Component {
        id: partFile

        FileView {
            required property string modelData

            path: root.pathOf(modelData)
            watchChanges: true
            onFileChanged: reload()
        }
    }

    Instantiator {
        id: styleFiles

        model: root.styles
        delegate: partFile
    }

    Instantiator {
        id: scriptFiles

        model: root.scripts
        delegate: partFile
    }
}
