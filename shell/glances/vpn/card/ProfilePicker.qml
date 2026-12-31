pragma ComponentBehavior: Bound

// The VPN card's Pritunl profile list and inline PIN/OTP prompt when a profile asks for authentication.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.vpn
import qs.ui
import qs.ui.scroll
import "../words.js" as Words

Column {
    id: picker

    property var deck: null
    readonly property bool prompting: Vpn.authProfile !== ""

    function takeKeys() {
        if (prompting)
            auth.focusInput();
    }

    function pick(profile) {
        if (!profile)
            return;
        if (profile.id === Vpn.countryId && (Vpn.on || Vpn.state === "connecting"))
            return;
        Vpn.connect(profile.id, "");
    }

    onPromptingChanged: {
        if (prompting)
            Qt.callLater(takeKeys);
        else
            auth.clear();
    }

    width: parent ? parent.width : 0
    spacing: 8

    ProfileAuth {
        id: auth

        visible: picker.prompting
    }

    Rectangle {
        id: box

        readonly property color tone: Qt.tint(Theme.sheet, Theme.fill)
        readonly property int rows: Math.max(2, Math.min(6, Vpn.profiles.length))

        width: parent.width
        height: rows * 36 + 12
        radius: 22
        color: Theme.fill

        ListView {
            id: list

            anchors.fill: parent
            anchors.margins: 6
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: Vpn.profiles
            delegate: ProfileRow {
                width: list.width
                onPicked: picker.pick(modelData)
            }

            EdgeScroll {}
        }

        Label {
            anchors.centerIn: parent
            size: 13
            color: Theme.inkDim
            text: qsTrId("glances.profilePicker.noPritunlProfiles")
            visible: Vpn.profiles.length === 0
        }

        EdgeFade {
            visible: list.contentY > list.originY + 1
            tone: box.tone
            atTop: true
        }
        EdgeFade {
            visible: list.contentY + list.height < list.originY + list.contentHeight - 1
            tone: box.tone
            atTop: false
        }
    }
}
