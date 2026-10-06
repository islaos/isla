pragma Singleton

// Dev only: the calendar items registered by ViewHook (the app's ViewState, cards, panels), shared by the calendar dev IPC.
import QtQuick
import Quickshell

// A singleton of the qs.dev.calendar module, so ViewHook (loaded by file
// path from the views) and SceneDev share one instance: a JS library would
// get one instance per import URL.
Singleton {
    // "name@screen" -> object.
    property var items: ({})

    function register(name: string, screen: string, item: var): void {
        items[name + "@" + screen] = item;
    }

    function unregister(name: string, screen: string, item: var): void {
        if (items[name + "@" + screen] === item)
            delete items[name + "@" + screen];
    }

    // The item `name` on `screen`, else on any screen, else null.
    function find(name: string, screen: string): var {
        if (items[name + "@" + screen])
            return items[name + "@" + screen];
        for (const key in items)
            if (key.split("@")[0] === name)
                return items[key];
        return null;
    }

    // "name@screen" of every registered item.
    function names(): var {
        return Object.keys(items);
    }
}
