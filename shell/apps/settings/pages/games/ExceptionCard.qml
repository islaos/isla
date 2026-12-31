// One exception on the Games page: the game's name and program with Remove, then its own frame rate limit (No limit, a preset or Custom).
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.profiles
import qs.services.state
import "games.js" as Rules
import "../../../../services/i18n/fill.js" as Fill

// Mail's rule card (RuleCard) laid out the same way. Keyboard stops
// (`focusAt`, -1 for none): the limit (Left and Right move it, Enter
// types a Custom rate), Remove, then the device profile and its choices
// while open. Changes go out as `limitPicked` and `removed`, which the page
// saves; the profile is GameProfiles'.
Column {
    id: card

    required property var modelData
    required property int index
    property int focusAt: -1

    signal limitPicked(int limit)
    signal removed
    signal leave

    readonly property int stops: 2 + (profile.visible ? profile.stops : 0)

    function press(k) {
        if (k === 0)
            limit.edit();
        else if (k === 1)
            remove.press();
        else
            profile.press(k - 2);
    }

    function adjust(k, dir) {
        if (k !== 0)
            return false;
        limit.step(dir);
        return true;
    }

    width: parent ? parent.width : 0
    spacing: 8
    bottomPadding: 12

    Item {
        width: parent.width
        height: 44

        Column {
            x: 12
            width: remove.x - x - 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: card.modelData.name
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: Rules.programLine(card.modelData.exe, card.modelData.wine)
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        PillButton {
            id: remove

            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            small: true
            text: qsTrId("settings.exceptionCard.remove")
            focused: card.focusAt === 1
            onClicked: card.removed()
        }
    }

    LimitChoice {
        id: limit

        x: 12
        width: parent.width - 24
        none: qsTrId("settings.exceptionCard.noLimit")
        label: Fill.fill(qsTrId("settings.exceptionCard.frameRateLimit"), [card.modelData.name])
        value: card.modelData.limit
        focused: card.focusAt === 0
        onPicked: l => card.limitPicked(l)
        onLeave: card.leave()
    }

    PickRow {
        id: profile

        readonly property var every: Profiles.find(GameProfiles.fallback)

        visible: SettingsApp.profiles.length > 0 && Profiles.list.length > 0
        title: qsTrId("settings.gamesPage.deviceProfile")
        options: [[null, qsTrId("settings.gamesPage.sameAsEveryGame").arg(every?.name ?? qsTrId("settings.gamesPage.none"))], ["", qsTrId("settings.gamesPage.none")]].concat(Profiles.list.map(p => [p.id, p.name]))
        current: GameProfiles.choiceOf(card.modelData)
        focusIndex: card.focusAt - 2
        onPicked: id => GameProfiles.setFor(card.modelData, id)
    }
}
