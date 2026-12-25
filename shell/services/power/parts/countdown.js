// The session countdown's words: each action's title and what it does.
.pragma library

// The countdown's words per action.
function action(a) {
    switch (a) {
        case "logout":
            return {
                title: "Log out",
                text: "Your apps close and Hyprland exits.",
            };
        case "reboot":
            return {
                title: "Restart",
                text: "Your apps close and the computer starts again.",
            };
    }
    return {
        title: "Shut down",
        text: "Your apps close and the computer turns off.",
    };
}
