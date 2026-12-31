// The headset's power: eco mode and how long with nothing playing before it sleeps.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.state
import qs.settings

Group {
    id: group

    required property var headset
    required property var keys

    readonly property bool hasEco: headset?.has("ecoMode") ?? false
    readonly property bool hasSleep: headset?.has("autoSleep") ?? false
    readonly property int minutes: headset?.value("autoSleep", 0) ?? 0
    readonly property var choices: [0, 5, 10, 15, 30]
    readonly property var stopRows: [hasEco ? eco : null, hasSleep ? sleep : null].filter(row => row !== null)
    readonly property var section: keys.group("headsetPower", headset?.online ? stopRows.length : 0, 1, i => stopRows[i] === eco && eco.flip(), (i, dir) => {
        if (stopRows[i] !== sleep)
            return false;
        seg.move(dir);
        return true;
    })
    readonly property var at: stopRows[keys.indexIn("headsetPower")] ?? null

    visible: (hasEco || hasSleep) && progress > 0.001

    Caption {
        text: qsTrId("settings.headsetPage.power")
    }

    SwitchRow {
        id: eco

        visible: group.hasEco
        glyph: Theme.glyph.powerSaver
        title: qsTrId("settings.headsetPage.ecoMode")
        sub: qsTrId("settings.headsetPage.lastsLongerOnACharge")
        checked: group.headset?.value("ecoMode", false) ?? false
        focused: group.at === eco
        onToggled: value => group.headset.set("ecoMode", value)
    }

    InfoRow {
        id: sleep

        visible: group.hasSleep
        glyph: Theme.glyph.powerSleep
        title: qsTrId("settings.headsetPage.autoSleep")
        sub: group.choices.includes(group.minutes) ? qsTrId("settings.headsetPage.withNothingPlaying") : qsTrId("settings.headsetPage.afterNMinutes").arg(group.minutes)
        wraps: true
        wrapsSub: true

        Segmented {
            id: seg

            label: sleep.title
            options: group.choices.map(n => [n, n === 0 ? qsTrId("settings.headsetPage.never") : qsTrId("settings.headsetPage.nMin").arg(n)])
            current: group.minutes
            tight: sleep.width < 500
            focused: group.at === sleep
            activeFocusOnTab: false
            onPicked: value => group.headset.set("autoSleep", value)
        }
    }
}
