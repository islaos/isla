// The session countdown's words: each action's heading, button, refusal and what it does.
.pragma library

// The countdown's words per action: %1 is the seconds left, or logind's refusal.
function action(a) {
    switch (a) {
        case "logout": // i18n: not text
            return {
                countdown: qsTrId("power.countdown.logOutInS"),
                now: qsTrId("power.countdown.logOutNow"),
                failed: qsTrId("power.countdown.couldNotLogOut"),
                text: qsTrId("power.countdown.yourAppsCloseAndHyprland"),
            };
        case "reboot": // i18n: not text
            return {
                countdown: qsTrId("power.countdown.restartInS"),
                now: qsTrId("power.countdown.restartNow"),
                failed: qsTrId("power.countdown.couldNotRestart"),
                text: qsTrId("power.countdown.yourAppsCloseAndThe"),
            };
    }
    return {
        countdown: qsTrId("power.countdown.shutDownInS"),
        now: qsTrId("power.countdown.shutDownNow"),
        failed: qsTrId("power.countdown.couldNotShutDown"),
        text: qsTrId("power.countdown.yourAppsCloseAndTheComputer"),
    };
}
