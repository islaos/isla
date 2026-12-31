// The session countdown's words: each action's heading, button, refusal and what it does.
.pragma library

// The countdown's words per action: %1 is the seconds left, or logind's refusal.
function action(a) {
    switch (a) {
        case "logout": // i18n: not text
            return {
                countdown: qsTr("Log out in %1 s"),
                now: qsTr("Log out now"),
                failed: qsTr("Could not log out: %1"),
                text: qsTr("Your apps close and Hyprland exits."),
            };
        case "reboot": // i18n: not text
            return {
                countdown: qsTr("Restart in %1 s"),
                now: qsTr("Restart now"),
                failed: qsTr("Could not restart: %1"),
                text: qsTr("Your apps close and the computer starts again."),
            };
    }
    return {
        countdown: qsTr("Shut down in %1 s"),
        now: qsTr("Shut down now"),
        failed: qsTr("Could not shut down: %1"),
        text: qsTr("Your apps close and the computer turns off."),
    };
}
