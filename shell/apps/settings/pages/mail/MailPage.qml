pragma ComponentBehavior: Bound

// The Settings app's Mail: which new mail shows a banner (Off, Matching rules, All new mail), the rules themselves, and the accounts Mail reads.
import QtQuick
import qs.apps.settings.parts
import qs.control
import qs.control.display
import qs.control.parts
import qs.services.state
import qs.settings
import "rules.js" as Rules

// docs/mail/README.md, "Notifications". Every change is saved at once as
// IslaSettings' `mailNotify`, which MailStore hands the helper; the
// helper decides what notifies. A message notifies when it matches any
// rule; a rule's set parts must all match. Keyboard stops: the mode
// (Left and Right), each rule's category (Left and Right), From and
// Search (Enter types), Remove, then Add rule and Online Accounts.
ControlPage {
    id: page

    readonly property var settings: IslaState.saved.mailNotify
    readonly property bool byRules: settings.mode === "rules"
    // Nix sets the mode and the rules together: nothing here takes input.
    readonly property bool locked: IslaState.nixSets("mailNotify")

    sections: [
        view.keys.group("mode", 1, 1, () => {}, (i, dir) => {
            mode.move(dir);
            return true;
        }),
        view.keys.group("rules", byRules && !locked ? settings.rules.length * 4 : 0, 1, i => page.card(i)?.press(i % 4), (i, dir) => page.card(i)?.adjust(i % 4, dir) ?? false),
        view.keys.group("add", byRules && !locked ? 1 : 0, 1, () => add.press()),
        view.keys.group("accounts", 1, 1, () => accounts.press())
    ]

    function save(next) {
        IslaState.setIslandPref("mailNotify", next);
    }

    function card(i) {
        return cards.itemAt(Math.floor(i / 4)) as RuleCard;
    }

    function focusIn(index) {
        const at = page.view.keys.indexIn("rules");
        return at >= 0 && Math.floor(at / 4) === index ? at % 4 : -1;
    }

    Group {
        shown: page.shown
        delay: 80

        InfoRow {
            glyph: Theme.glyph.mail
            title: qsTr("Notifications")
            nixKey: "mailNotify" // i18n: not text
            sub: qsTr("Banners for new mail")

            Segmented {
                id: mode

                label: qsTr("Notifications")
                options: Rules.modes()
                current: page.settings.mode
                focused: page.view.keys.indexIn("mode") === 0
                onPicked: value => page.save(Rules.setMode(page.settings, value))
            }
        }

        Hint {
            text: Rules.modeHint(page.settings)
        }
    }

    Group {
        shown: page.shown && page.byRules
        enabled: !page.locked
        delay: 120

        Caption {
            text: qsTr("Rules")
        }

        Repeater {
            id: cards

            model: page.settings.rules

            delegate: RuleCard {
                focusAt: page.focusIn(index)
                onChanged: (key, value) => page.save(Rules.setRule(page.settings, index, key, value))
                onRemoved: page.save(Rules.remove(page.settings, index))
                onLeave: page.view.keys.forceActiveFocus()
            }
        }

        Item {
            width: parent.width
            height: add.height + 8

            PillButton {
                id: add

                x: 4
                y: 4
                width: parent.width - 8
                small: true
                text: qsTr("Add rule")
                focused: page.view.keys.indexIn("add") === 0
                onClicked: page.save(Rules.add(page.settings))
            }
        }

        Hint {
            topPadding: 12
            text: qsTr("A new message shows a banner when it matches any rule. Within a rule, every part you set must match; a rule with nothing set matches every message. From takes a name or an address; the search takes Gmail's own words (from:, subject:, has:attachment, label:).")
        }
    }

    AccountsGroup {
        id: accounts

        shown: page.shown
        delay: 160
        focused: page.view.keys.indexIn("accounts") === 0
    }
}
