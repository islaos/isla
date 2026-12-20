// The launcher's body for its mode: apps and system results, calculator, emoji or clipboard, one at a time.
pragma ComponentBehavior: Bound
import QtQuick
import qs.launcher.apps
import qs.launcher.calc
import qs.launcher.clipboard
import qs.launcher.emoji

Loader {
    id: loader

    property string mode: ""
    property string query: ""
    // The launcher is on screen (the apps list refreshes then).
    property bool live: false

    signal menuRequested(var list, Item row, real x, real y)

    sourceComponent: {
        switch (mode) {
        case "calc":
            return calcBody;
        case "emoji":
            return emojiBody;
        case "clip":
            return clipBody;
        default:
            return appsBody;
        }
    }

    Component {
        id: appsBody

        AppsBody {
            onMenuRequested: (list, row, x, y) => loader.menuRequested(list, row, x, y)
            query: loader.query
            live: loader.live
        }
    }

    Component {
        id: calcBody

        CalcBody {
            query: loader.query
        }
    }

    Component {
        id: emojiBody

        EmojiBody {
            query: loader.query
        }
    }

    Component {
        id: clipBody

        ClipBody {
            onMenuRequested: (list, row, x, y) => loader.menuRequested(list, row, x, y)
            query: loader.query
        }
    }
}
