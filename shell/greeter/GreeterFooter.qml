// The greeter card's footer: the keyboard layout chip, and one Power button whose menu holds Sleep, Restart and Shut down.
import QtQuick
import qs.lock.form
import qs.services.state

// The mock's footer: no line above, 52 high. The chip is on the left, the
// Power button on the right; pressing it asks the surface to open the
// menu at the button (the card clips, the surface does not). Tab goes
// field, send, account, layout, Power.
Item {
    id: footer

    signal powerRequested(Item button)

    implicitHeight: 52

    GreeterChip {
        anchors.verticalCenter: parent.verticalCenter
    }

    FooterButton {
        id: power

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.power
        label: qsTrId("greeter.greeterFooter.power")
        Accessible.description: qsTrId("greeter.greeterFooter.opensThePowerMenu")
        onClicked: footer.powerRequested(power)
    }
}
