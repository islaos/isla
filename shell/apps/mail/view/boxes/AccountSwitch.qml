pragma ComponentBehavior: Bound

// The account switcher at the box pane's head (two or more accounts): the current address, opening the others under it; as a rail, its avatar steps to the next.
import QtQuick
import qs.apps.mail
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import qs.ui.motion
import "../kit/glyphs.js" as G

Column {
    id: sw

    property bool rail: false
    property bool expanded: false
    readonly property var accounts: MailStore.accounts || []
    readonly property var current: accounts.find(a => a.id === MailStore.account) || null

    function pick(id) {
        expanded = false;
        if (id !== MailStore.account)
            MailStore.account = id;
    }

    function next() {
        const i = accounts.findIndex(a => a.id === MailStore.account);
        pick(accounts[(i + 1) % accounts.length].id);
    }

    spacing: 2

    AccountLine {
        width: sw.width
        account: sw.current
        head: true
        onClicked: sw.rail ? sw.next() : (sw.expanded = !sw.expanded)
    }

    Repeater {
        model: sw.expanded && !sw.rail ? sw.accounts.filter(a => a.id !== MailStore.account) : []

        AccountLine {
            required property var modelData

            width: sw.width
            account: modelData
            onClicked: sw.pick(modelData.id)
        }
    }

    component AccountLine: Rectangle {
        id: line

        property var account: null
        property bool head: false
        readonly property bool bad: !!account && account.state !== "ok"

        signal clicked

        height: 36
        radius: 18
        color: mouse.containsMouse ? Theme.fill : Qt.alpha(Theme.fill, 0)

        Accessible.role: Accessible.Button
        readonly property string email: account ? account.email : ""
        Accessible.name: line.head ? (sw.rail ? qsTrId("mail.accountSwitch.accountSwitchToTheNext") : qsTrId("mail.accountSwitch.account")).arg(email) : qsTrId("mail.accountSwitch.switchTo").arg(email)

        Avatar {
            id: face

            x: sw.rail ? (line.width - width) / 2 : 6
            anchors.verticalCenter: parent.verticalCenter
            size: 24
            person: line.account ? {
                name: "",
                email: line.account.email
            } : null
        }
        Text {
            anchors.left: face.right
            anchors.leftMargin: 8
            anchors.right: tail.left
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            visible: !sw.rail
            text: line.account ? line.account.email : ""
            textFormat: Text.PlainText
            elide: Text.ElideMiddle
            font.family: Theme.font
            font.pixelSize: Theme.fs(12.5)
            font.weight: line.head ? Font.Bold : Font.Normal
            color: line.head ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
        }
        Glyph {
            id: tail

            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            visible: !sw.rail
            text: line.bad ? G.alert : line.head ? (sw.expanded ? G.chevronUp : G.chevronDown) : (line.account && line.account.kind === "workspace" ? G.briefcase : "")
            size: 14
            color: line.bad ? Theme.danger : Theme.inkFaint
        }
        MotionArea {
            id: mouse

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: line.clicked()
        }
    }
}
