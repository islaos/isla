// A view's hold on the VPN's 10 s status poll: while `active` (the card on screen) Vpn polls, catching what no link event says.
import QtQuick

QtObject {
    property bool active: false
    property bool held: false

    function apply() {
        const want = active;
        if (want === held)
            return;
        held = want;
        Vpn.watchers += want ? 1 : -1;
    }

    onActiveChanged: apply()
    Component.onCompleted: apply()
    Component.onDestruction: {
        active = false;
        apply();
    }
}
