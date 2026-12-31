pragma ComponentBehavior: Bound

// The Settings app's Sound adds this group: each sound card's profile from a pick list, and PipeWire's sample rate for the session (Automatic, 44.1, 48 or 96 kHz).
import QtQuick
import Quickshell
import qs.control.display
import qs.control.parts
import qs.control.states
import qs.services.audio
import qs.services.state
import qs.settings

// PROGRAM "Deferred to slice 15": the Sound page's More settings, "Card
// profiles, sample rate". Read as the section opens (Cards.refresh). One
// card's pick list is open at a time. Keyboard stops (`stops`): each
// card's row and, while open, its profiles; then the rate (Left and
// Right move it).
Group {
    id: group

    property int focusIndex: -1
    property int openId: -1

    readonly property var spans: Cards.cards.map(c => 1 + (c.id === openId ? c.profiles.length : 0))
    readonly property int cardStops: spans.reduce((a, b) => a + b, 0)
    readonly property int stops: cardStops + 1
    readonly property var rateOptions: [[0, qsTrId("control.cardsGroup.automatic")], [44100, "44.1 kHz"], [48000, "48 kHz"], [96000, "96 kHz"]] // i18n: not text

    // Card `n` and the stop inside it for the group's stop `i`.
    function locate(i) {
        let at = i;
        for (let n = 0; n < spans.length; n++) {
            if (at < spans[n])
                return {
                    n: n,
                    at: at
                };
            at -= spans[n];
        }
        return null;
    }

    function activate(i) {
        const p = locate(i);
        if (!p)
            return;
        const card = Cards.cards[p.n];
        if (p.at === 0)
            toggle(card.id);
        else
            Cards.setProfile(card, card.profiles[p.at - 1].index);
    }

    function adjust(i, dir) {
        if (i !== cardStops)
            return false;
        rate.move(dir);
        return true;
    }

    function toggle(id) {
        openId = openId === id ? -1 : id;
    }

    Component.onCompleted: Cards.refresh()

    Caption {
        text: qsTrId("control.cardsGroup.cardProfiles")
    }

    LoadingBar {
        x: 12
        width: parent.width - 24
        visible: !Cards.loaded
        label: qsTrId("control.cardsGroup.readingTheSoundCards")
    }

    Text {
        x: 12
        width: parent.width - 24
        visible: Cards.loaded && Cards.cards.length === 0
        topPadding: 8
        bottomPadding: 12
        wrapMode: Text.WordWrap
        text: qsTrId("control.cardsGroup.noSoundCardWithProfiles")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Repeater {
        model: ScriptModel {
            values: Cards.cards
            objectProp: "id"
        }

        delegate: CardRow {
            required property var modelData
            required property int index

            readonly property int first: group.spans.slice(0, index).reduce((a, b) => a + b, 0)

            card: modelData
            open: modelData.id === group.openId
            focusIndex: group.focusIndex >= first && group.focusIndex < first + group.spans[index] ? group.focusIndex - first : -1
            onToggled: group.toggle(modelData.id)
        }
    }

    ErrorLine {
        x: 12
        width: parent.width - 24
        visible: Cards.error !== ""
        text: Cards.error
    }

    InfoRow {
        title: qsTrId("control.cardsGroup.sampleRate")
        sub: Cards.forceRate !== 0 ? qsTrId("control.cardsGroup.forThisSessionUntilPipewire") : Cards.rate > 0 ? qsTrId("control.cardsGroup.automaticRunningAt").arg(Cards.khz(Cards.rate)) : qsTrId("control.cardsGroup.automaticNothingPlaying")

        Segmented {
            id: rate

            label: qsTrId("control.cardsGroup.sampleRate")
            options: group.rateOptions
            current: group.rateOptions.some(o => o[0] === Cards.forceRate) ? Cards.forceRate : 0
            focused: group.focusIndex === group.cardStops
            onPicked: value => Cards.setRate(value)
        }
    }
}
