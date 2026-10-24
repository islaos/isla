// The polkit dialog's words: the title, the app a request came from (the program of its process's nearest ancestor that owns a window), the text, the field's placeholder, the errors and the Details values; every name a program or user chose made safe (services/text/names.js).
.pragma library
.import "../text/names.js" as Clean

// The nearest of `ancestry` ([{pid, name, exe}], the subject first; the
// name and path of the executable the kernel reports, from isla-system)
// whose pid owns one of `windows` (HyprlandToplevels with their IPC
// objects): {pid, name, exe, klass}, or null when none does. Never a
// guess: no window, or a program that could not be read, no origin.
function origin(ancestry, windows) {
    if (!ancestry || ancestry.length === 0)
        return null;
    const classes = {};
    for (const w of windows) {
        const ipc = w.lastIpcObject;
        if (ipc && typeof ipc.pid === "number" && ipc.pid > 1)
            classes[ipc.pid] = String(ipc.class ?? "");
    }
    for (const a of ancestry) {
        if (a.name && classes[a.pid] !== undefined)
            return {
                pid: a.pid,
                name: a.name,
                exe: a.exe ?? "",
                klass: classes[a.pid]
            };
    }
    return null;
}

// "{program} wants to {what}", the program's name isolated so it cannot
// reorder the words around it; polkit's own message when it has another
// shape or no program is known.
function title(request) {
    if (request.name && request.wants)
        return Clean.isolate(request.name, "") + " wants to " + request.wants;
    const message = String(request.message ?? "").trim();
    return message !== "" ? message : "Authentication is required";
}

function text(app) {
    return (app ? "Started from " + Clean.isolate(app, "") + ". " : "") + "Type your password to allow it.";
}

// PAM's prompt as the field's placeholder: "Password" for a password
// prompt, else PAM's own words without the trailing colon.
function placeholder(prompt) {
    const p = String(prompt ?? "").trim().replace(/:$/, "").trim();
    return p === "" || /^password$/i.test(p) ? "Password" : p;
}

// A wrong response, with PAM's own explanation when it gave one (a count of
// tries left comes only from there).
function failed(pam) {
    return "That password did not work." + (pam ? " " + pam : "");
}

// A request that ended before any password, by isla-system's reason.
function failure(reason) {
    if (reason === "timeout")
        return "The password check stopped answering.";
    return "The password check could not start.";
}

// A user's names come from the password database, which a user may edit
// (chfn): made safe like any other name.
function identity(user) {
    if (!user)
        return "";
    const login = Clean.safe(user.name, String(user.uid));
    const full = user.fullName ? Clean.safe(user.fullName, "") : "";
    const name = full !== "" && full !== login ? Clean.isolate(full, "") + " (" + login + ")" : login;
    return user.me ? name + ", you" : name;
}

function process(pid, from) {
    if (pid === null || pid === undefined)
        return "Unknown";
    return "pid " + pid + (from ? ", from " + Clean.isolate(from.name, "") : "");
}

// "{login} (you)" for the user choice.
function login(user) {
    const name = Clean.safe(user.name, String(user.uid));
    return user.me ? name + " (you)" : name;
}
