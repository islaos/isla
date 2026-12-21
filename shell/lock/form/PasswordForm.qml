// The lock's password form: the field, and under it the Caps Lock line or what went wrong; a wrong password shakes it.
import QtQuick
import qs.services.lock
import qs.services.state
import qs.ui
import "../../services/lock/words.js" as Words

// HANDOFF "Slice 14": under the field, 8 apart and centred, "Caps Lock is
// off" `fs(12)` `inkFaint`, "Caps Lock is on" in `warning`; a wrong
// password "That password did not work. Try again." in `danger` with the
// alert glyph, the field cleared, and the form shakes 360 ms (none under
// reduced motion). A PAM error says so the same way, and whatever PAM
// itself says (a second prompt, a lockout) takes the line, in `danger`
// when PAM marks it an error.
Column {
    id: form

    property alias active: field.active
    property var auth: LockAuth
    property alias actionLabel: field.actionLabel
    property alias busyText: field.busyText
    property alias spin: field.spin
    // Another view takes the slot (the account list, the countdown): the
    // form fades out in 180 ms and stops taking the pointer and the keys.
    property bool away: false

    opacity: away ? 0 : 1
    visible: opacity > 0
    enabled: !away

    Behavior on opacity {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    spacing: 8

    function focusInput() {
        field.focusInput();
    }

    transform: Translate {
        id: shift
    }

    PasswordField {
        id: field

        auth: form.auth
        width: form.width
    }

    Row {
        id: lineRow

        readonly property string tone: Words.tone(form.auth.failure, LockKeyboard.capsLock, form.auth.message, form.auth.messageIsError)

        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8

        Glyph {
            anchors.verticalCenter: line.verticalCenter
            visible: lineRow.tone === "danger"
            size: 14
            color: Theme.danger
            text: Theme.glyph.alert
        }
        Text {
            id: line

            width: Math.min(implicitWidth, form.width - 24)
            elide: Text.ElideRight
            text: Words.line(form.auth.failure, LockKeyboard.capsLock, form.auth.message)
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: lineRow.tone === "danger" ? Theme.danger : lineRow.tone === "warning" ? Theme.warning : Theme.inkFaint
            renderType: Theme.textRendering

            Accessible.role: lineRow.tone === "danger" ? Accessible.AlertMessage : Accessible.StaticText
            Accessible.name: text
        }
    }

    Connections {
        target: form.auth

        function onTriesChanged() {
            if (!Theme.reducedMotion)
                shake.restart();
        }
    }

    // 360 ms, a decaying sway: 10, 8, 5, 2 px either side.
    SequentialAnimation {
        id: shake

        NumberAnimation {
            target: shift
            property: "x"
            to: -10
            duration: 45
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: shift
            property: "x"
            to: 8
            duration: 70
            easing.type: Easing.InOutQuad
        }
        NumberAnimation {
            target: shift
            property: "x"
            to: -5
            duration: 70
            easing.type: Easing.InOutQuad
        }
        NumberAnimation {
            target: shift
            property: "x"
            to: 2
            duration: 70
            easing.type: Easing.InOutQuad
        }
        NumberAnimation {
            target: shift
            property: "x"
            to: 0
            duration: 105
            easing.type: Easing.OutQuad
        }
    }
}
