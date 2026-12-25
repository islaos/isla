// The alarms behind TimerService: an in-memory list ({ time "07:00", days "Weekdays", weekdays [1..5], on }) checked every 15 s, which says `due` once for the minute an enabled alarm matches.
import QtQuick

QtObject {
    id: root

    property var list: []
    property string _last: ""

    signal due

    function set(index, on) {
        const next = list.slice();
        if (index < 0 || index >= next.length)
            return;
        next[index] = Object.assign({}, next[index], {
            on: on
        });
        list = next;
    }

    function check() {
        const now = new Date();
        const hm = Qt.formatTime(now, "hh:mm");
        const key = Qt.formatDate(now, "yyyy-MM-dd") + " " + hm;
        if (key === _last)
            return;
        const hit = list.some(a => a.on && a.time === hm && !(a.weekdays && a.weekdays.indexOf(now.getDay()) < 0));
        if (!hit)
            return;
        _last = key;
        due();
    }

    property Timer ticker: Timer {
        interval: 15000
        repeat: true
        running: root.list.some(a => a.on)
        onTriggered: root.check()
    }
}
