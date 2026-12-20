// The ICS form's check line: valid, reading or what went wrong with the pasted address.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts

Item {
    id: root

    property string phase
    property string message
    property int count: 0
    property string label

    visible: phase !== ""
    implicitHeight: verdict.implicitHeight

    Glyph {
        y: 1
        text: root.phase === "ok" ? Icons.checkCircle : root.phase === "reading" ? Icons.loading : Icons.alertCircle
        size: 15
        color: root.phase === "ok" ? Theme.success : root.phase === "reading" ? Theme.inkFaint : Theme.danger
    }
    BodyText {
        id: verdict

        x: 23
        width: parent.width - x
        size: 12.5
        line: 17
        color: root.phase === "bad" || root.phase === "failed" ? Theme.danger : Theme.inkDim
        text: {
            if (root.phase === "ok")
                return "<font color=\"" + Theme.ink + "\"><b>Valid secret address.</b></font> Read just now: " + root.count + " events from " + root.label + ".";
            if (root.phase === "reading")
                return "Reading the address…";
            if (root.phase === "failed")
                return "Could not read this address" + (root.message !== "" ? ": " + root.message : ".");
            return root.message;
        }
    }
}
