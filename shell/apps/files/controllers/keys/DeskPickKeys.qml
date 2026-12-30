// The Desk's keys during a pick, before the listing's.
import QtQuick

QtObject {
    id: root

    required property var desk

    // Ctrl shortcuts that stay on during a pick (they only look or move).
    readonly property var passKeys: [Qt.Key_C, Qt.Key_L, Qt.Key_F, Qt.Key_H, Qt.Key_R, Qt.Key_1, Qt.Key_2, Qt.Key_Equal, Qt.Key_Plus, Qt.Key_Minus, Qt.Key_0]

    function printable(event) {
        return event.text.length === 1 && event.text.charCodeAt(0) > 32 && !(event.modifiers & Qt.MetaModifier);
    }

    // Keys during a pick, before the Desk's: true or false when decided
    // here, undefined to let handleKey go on. Edits that move, delete or
    // print are off; typing during a save goes to the name.
    function decide(event) {
        if (desk.rename.path !== "" || desk.searching)
            return undefined;
        if (event.modifiers & Qt.ControlModifier)
            return ctrlKey(event.key);
        if (event.modifiers & Qt.AltModifier)
            return undefined;
        return plainKey(event);
    }

    function plainKey(event) {
        if (event.key === Qt.Key_Delete || event.key === Qt.Key_F2)
            return true;
        if (!desk.pick.save || !printable(event))
            return undefined;
        desk.pick.typeName(event.text);
        return true;
    }

    function ctrlKey(key) {
        const pick = desk.pick;
        if (key === Qt.Key_A) {
            if (!pick.save)
                return pick.many ? undefined : true;
            pick.nameField.forceActiveFocus();
            pick.nameField.selectAll();
            return true;
        }
        if (key === Qt.Key_N)
            return pick.save || pick.folders ? undefined : true;
        return passKeys.indexOf(key) >= 0 ? undefined : true;
    }
}
