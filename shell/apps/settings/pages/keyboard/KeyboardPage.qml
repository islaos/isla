pragma ComponentBehavior: Bound

// The Settings app's Keyboard: a Keychron keyboard found, the layouts in Hyprland's order with the active one marked and Move up on the rest, and Next layout's key.
import QtQuick
import qs.apps.settings.parts
import qs.control
import qs.control.display
import qs.control.parts
import qs.control.states
import qs.services.keyboard
import qs.services.state
import qs.services.system

// HANDOFF "Slice 15", Keyboard. Hyprland changes the order at runtime
// (services/keyboard/Layouts), so Move up applies at once and is kept in
// Isla's state over the Nix config's order, which stays the source of the
// layouts themselves. The active layout is the one Hyprland reports
// (Osd.layoutName). Keyboard stops: Keychron Launcher, each Move up.
ControlPage {
    id: page

    // Nix sets the order (modules.isla.settings): Move up takes no input.
    readonly property bool locked: IslaState.nixSets("kbLayouts") || IslaState.nixSets("kbVariants")

    sections: [keychron.section, view.keys.group("order", locked ? 0 : Math.max(0, Layouts.layouts.length - 1), 1, i => Layouts.moveUp(i + 1))]

    // The keymap Hyprland switched to last (Osd), or the one read with
    // the layouts when that is newer than any switch (a new order).
    readonly property string activeName: Osd.layoutName !== "" ? Osd.layoutName : Layouts.activeName

    function active(layout) {
        return activeName !== "" && layout.name === activeName;
    }

    onShownChanged: if (shown)
        Layouts.refresh()

    // A new order: the keyboards start on its first layout.
    Connections {
        target: Layouts

        function onActiveNameChanged() {
            if (Layouts.activeName !== "")
                Osd.layoutName = Layouts.activeName;
        }
    }

    KeychronGroup {
        id: keychron

        keys: page.view.keys
        shown: page.shown
        delay: 40
    }

    Group {
        shown: page.shown
        delay: 80

        Caption {
            text: qsTrId("settings.keyboardPage.layoutsInOrder")
        }

        LoadingBar {
            x: 12
            width: parent.width - 24
            visible: !Layouts.loaded
            label: qsTrId("settings.keyboardPage.readingTheLayouts")
        }

        Repeater {
            model: Layouts.layouts

            delegate: InfoRow {
                id: layoutRow

                required property var modelData
                required property int index

                glyph: Theme.glyph.translate
                title: modelData.name
                sub: modelData.variant !== "" ? modelData.code + ", " + modelData.variant : modelData.code

                Row {
                    spacing: 12

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: page.active(layoutRow.modelData)
                        text: qsTrId("settings.keyboardPage.active")
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        font.weight: Font.Bold
                        color: Theme.accent
                        renderType: Theme.textRendering
                    }

                    PillButton {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: layoutRow.index > 0
                        small: true
                        available: !page.locked
                        text: qsTrId("settings.keyboardPage.moveUp")
                        focused: page.view.keys.indexIn("order") === layoutRow.index - 1
                        onClicked: Layouts.moveUp(layoutRow.index)
                    }
                }
            }
        }

        InfoRow {
            title: qsTrId("settings.keyboardPage.nextLayout")
            sub: qsTrId("settings.keyboardPage.showsTheLayoutOnThe")

            Keycap {
                keys: "Super+Space" // i18n: not text
            }
        }

        Hint {
            text: page.locked ? qsTrId("settings.keyboardPage.setInTheNixConfiguration") : qsTrId("settings.keyboardPage.theFirstLayoutIsThe")
        }
    }
}
