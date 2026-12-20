// Which of a conversation's messages are open: the last and the unread ones to start, then by clicks.
import QtQuick

QtObject {
    id: root

    // Message id: open.
    property var open: ({})
    property string openFor: ""

    // Set once per conversation; true when it was (re)set.
    function reset(loaded) {
        if (!loaded || openFor === loaded.thread.id)
            return false;
        const map = {};
        const list = loaded.messages || [];
        list.forEach((m, i) => map[m.id] = i === list.length - 1 || !!m.unread);
        open = map;
        openFor = loaded.thread.id;
        return true;
    }

    function toggle(id) {
        const map = Object.assign({}, open);
        map[id] = !map[id];
        open = map;
    }
}
