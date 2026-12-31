// One Mail notification rule on the Mail page: its summary and Remove, the category choice, the From field and the Gmail search field.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.settings
import "rules.js" as Rules
import "../../../../services/i18n/fill.js" as Sentence

// Four keyboard stops (`focusAt`, -1 for none): the category (Left and
// Right move it), From and Search (Enter types) and Remove. Every change
// goes out as `changed(key, value)`; the page saves it.
Column {
    id: card

    required property var modelData
    required property int index
    property int focusAt: -1

    signal changed(string key, string value)
    signal removed
    signal leave

    function press(k) {
        if (k === 1)
            from.edit();
        else if (k === 2)
            query.edit();
        else if (k === 3)
            remove.press();
    }

    function adjust(k, dir) {
        if (k !== 0)
            return false;
        category.move(dir);
        return true;
    }

    width: parent ? parent.width : 0
    spacing: 8
    bottomPadding: 12

    Item {
        width: parent.width
        height: 32

        Text {
            x: 12
            width: remove.x - x - 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: Sentence.fill(qsTrId("settings.ruleCard.rule"), [card.index + 1, Rules.ruleLine(card.modelData)])
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        PillButton {
            id: remove

            anchors.right: parent.right
            anchors.rightMargin: 12
            small: true
            text: qsTrId("settings.ruleCard.remove")
            focused: card.focusAt === 3
            onClicked: card.removed()
        }
    }

    Segmented {
        id: category

        x: 12
        label: qsTrId("settings.ruleCard.category")
        options: Rules.categories()
        current: card.modelData.category ?? ""
        focused: card.focusAt === 0
        onPicked: value => card.changed("category", value)
    }

    RuleField {
        id: from

        x: 12
        width: parent.width - 24
        glyph: Theme.glyph.mail
        label: qsTrId("settings.ruleCard.from")
        placeholder: qsTrId("settings.ruleCard.fromANameOrAn")
        value: card.modelData.from ?? ""
        focused: card.focusAt === 1
        // i18n: not text
        onCommitted: text => card.changed("from", text)
        onLeave: card.leave()
    }

    RuleField {
        id: query

        x: 12
        width: parent.width - 24
        glyph: Theme.glyph.search
        label: qsTrId("settings.ruleCard.gmailSearch")
        placeholder: qsTrId("settings.ruleCard.gmailSearchOptionalHasAttachment")
        value: card.modelData.query ?? ""
        focused: card.focusAt === 2
        // i18n: not text
        onCommitted: text => card.changed("query", text)
        onLeave: card.leave()
    }
}
