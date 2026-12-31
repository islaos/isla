pragma ComponentBehavior: Bound

// The Settings app's Focus: whether the block is on now, time off, its schedule, and the sites and apps it blocks; inside the window only edits that block more go through.
import QtQuick
import qs.apps.settings.parts
import qs.control
import qs.control.display
import qs.control.parts
import qs.control.states
import qs.services.focus
import qs.services.state
import "../../../../services/i18n/fill.js" as Fill

// config.json is the user's (FocusConfig); root applies it within a
// second and reports in status.json (Focus). Without the system half
// (modules.isla.focus) the page says so and edits nothing. Keyboard
// stops: time off's day and button, From and To, each site's Remove and the site field, each app's
// Remove, Add app and the picker.
ControlPage {
    id: page

    sections: [view.keys.group("off", timeOff.stops, timeOff.stops, i => timeOff.press(i), (i, dir) => timeOff.step(i, dir)), view.keys.group("times", 2, 2, i => schedule.edit(i), (i, dir) => {
            schedule.step(i, dir);
            return true;
        }), view.keys.group("sites", sites.count + 1, 1, i => sites.press(i)), view.keys.group("apps", apps.count + 1, 1, i => apps.press(i)), view.keys.group("picker", apps.pickerStops, 1, i => apps.pickerPress(i))]

    function back() {
        page.view.keys.forceActiveFocus();
    }

    function stateLine() {
        if (Focus.offUntil !== "")
            return Fill.fill(qsTrId("settings.focusPage.timeOffThrough"), [timeOff.label(Focus.offUntil)]);
        if (Focus.active)
            return Fill.fill(qsTrId("settings.focusPage.blockingNowUntil"), [Focus.windowEnd]);
        if (Focus.paused)
            return Fill.fill(qsTrId("settings.focusPage.pausedUntil"), [Qt.formatTime(new Date(Focus.pausedUntil * 1000), "HH:mm")]); // i18n: not text
        return qsTrId("settings.focusPage.notBlockingNow");
    }

    Group {
        shown: page.shown
        delay: 40

        ErrorLine {
            x: 12
            width: parent.width - 24
            topPadding: 12
            bottomPadding: 12
            visible: !Focus.installed
            text: qsTrId("settings.focusPage.focusIsntSetUpOn")
        }

        InfoRow {
            visible: Focus.installed
            glyph: Theme.glyph.focus
            glyphColor: Focus.active ? Theme.accent : Theme.ink
            title: page.stateLine()
            sub: Focus.locked ? qsTrId("settings.focusPage.untilThenYouCanAdd") : qsTrId("settings.focusPage.editsApplyWithinASecond")
        }

        Hint {
            text: Focus.locked ? qsTrId("settings.focusPage.toGetInNowUse") : ""
        }
    }

    TimeOffGroup {
        id: timeOff

        shown: page.shown
        delay: 60
        visible: Focus.installed
        focusAt: page.view.keys.indexIn("off")
    }

    ScheduleGroup {
        id: schedule

        shown: page.shown
        delay: 80
        visible: Focus.installed
        focusAt: page.view.keys.indexIn("times")
    }

    SitesGroup {
        id: sites

        shown: page.shown
        delay: 120
        visible: Focus.installed
        focusAt: page.view.keys.indexIn("sites")
        onLeave: page.back()
    }

    AppsGroup {
        id: apps

        shown: page.shown
        delay: 160
        visible: Focus.installed
        focusAt: page.view.keys.indexIn("apps")
        pickerAt: page.view.keys.indexIn("picker")
        onLeave: page.back()
    }
}
