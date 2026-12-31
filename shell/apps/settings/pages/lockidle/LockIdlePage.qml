// The Settings app's Lock and idle: Lock after, Turn off monitors after, Lock before sleep, Apps can keep the screen awake, and Preview the lock screen.
import QtQuick
import qs.apps.settings.parts
import qs.control
import qs.control.display
import qs.control.parts
import qs.services.power
import qs.services.state
import qs.settings

// HANDOFF "Slice 14" and "Slice 15". Every choice goes to idle.json
// (IdleSettings.set), which restarts isla-idle with it (modules/lock). The
// lock screen is a fixed design, so the section only says what it shows
// and previews it: Preview locks for real (isla-lock, ISLA_LOCKER), which
// a password ends. Shown only where modules.isla.lock runs (the sidebar's
// `needs: "lock"`). Keyboard stops: the two times (Left and Right), the
// two switches, Preview.
ControlPage {
    id: page

    readonly property var lockOptions: withOwn([[300, "5 min"], [600, "10 min"], [1800, "30 min"], [0, qsTrId("settings.lockIdlePage.never")]], IdleSettings.lockAfter) // i18n: not text
    readonly property var offOptions: withOwn([[60, "1 min"], [300, "5 min"], [0, qsTrId("settings.lockIdlePage.never")]], IdleSettings.monitorsOffAfter) // i18n: not text

    sections: [view.keys.group("idle", 4, 1, i => page.press(i), (i, dir) => page.adjust(i, dir)), view.keys.group("lock", 1, 1, () => preview.press())]

    // A time set elsewhere (by hand in idle.json) shows as its own choice.
    function withOwn(options, value) {
        if (options.some(o => o[0] === value))
            return options;
        const own = [value, qsTrId("settings.lockIdlePage.min").arg(Math.round(value / 60))];
        return options.slice(0, -1).concat([own]).sort((a, b) => a[0] - b[0]).concat([options[options.length - 1]]);
    }

    function press(i) {
        if (i === 2)
            beforeSleep.flip();
        else if (i === 3)
            apps.flip();
    }

    function adjust(i, dir) {
        if (i > 1)
            return false;
        (i === 0 ? lockAfter : monitorsOff).move(dir);
        return true;
    }

    function previewLock() {
        SettingsApp.dismiss();
        Session.lock();
    }

    Group {
        shown: page.shown
        delay: 80

        InfoRow {
            title: qsTrId("settings.lockIdlePage.lockAfter")
            sub: qsTrId("settings.lockIdlePage.withNoInput")

            Segmented {
                id: lockAfter

                label: qsTrId("settings.lockIdlePage.lockAfter")
                options: page.lockOptions
                current: IdleSettings.lockAfter
                focused: page.view.keys.indexIn("idle") === 0
                onPicked: value => IdleSettings.set("lockAfter", value)
            }
        }

        InfoRow {
            title: qsTrId("settings.lockIdlePage.turnOffMonitorsAfter")
            sub: qsTrId("settings.lockIdlePage.withNoInputLockedOr")

            Segmented {
                id: monitorsOff

                label: qsTrId("settings.lockIdlePage.turnOffMonitorsAfter")
                options: page.offOptions
                current: IdleSettings.monitorsOffAfter
                focused: page.view.keys.indexIn("idle") === 1
                onPicked: value => IdleSettings.set("monitorsOffAfter", value)
            }
        }

        SwitchRow {
            id: beforeSleep

            title: qsTrId("settings.lockIdlePage.lockBeforeSleep")
            sub: IdleSettings.lockBeforeSleep ? qsTrId("settings.lockIdlePage.suspendAlwaysLocksFirst") : qsTrId("settings.lockIdlePage.theComputerWakesUpUnlocked")
            checked: IdleSettings.lockBeforeSleep
            focused: page.view.keys.indexIn("idle") === 2
            onToggled: value => IdleSettings.set("lockBeforeSleep", value)
        }

        SwitchRow {
            id: apps

            title: qsTrId("settings.lockIdlePage.appsCanKeepTheScreen")
            sub: IdleSettings.appsKeepAwake ? qsTrId("settings.lockIdlePage.videosCallsAndGamesThat") : qsTrId("settings.lockIdlePage.playersAndBrowsersNoLonger")
            checked: IdleSettings.appsKeepAwake
            focused: page.view.keys.indexIn("idle") === 3
            onToggled: value => IdleSettings.set("appsKeepAwake", value)
        }
    }

    Group {
        shown: page.shown
        delay: 120

        Caption {
            text: qsTrId("settings.lockIdlePage.lockScreen")
        }

        Hint {
            text: qsTrId("settings.lockIdlePage.aFixedDesignTheClock")
        }

        PillButton {
            id: preview

            // Across the group, as the concept draws it.
            x: 4
            width: parent.width - 8
            small: true
            glyph: Theme.glyph.lock
            text: qsTrId("settings.lockIdlePage.previewTheLockScreen")
            focused: page.view.keys.indexIn("lock") === 0
            onClicked: page.previewLock()
        }
    }
}
