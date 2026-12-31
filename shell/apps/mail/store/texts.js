// Mail's store words: the boxes' display names by role, the triage toasts and the line an error code reads as.
.pragma library

const ROLE_NAMES = {
    inbox: "Inbox", // i18n: not text
    starred: "Starred", // i18n: not text
    important: "Important", // i18n: not text
    sent: "Sent", // i18n: not text
    drafts: "Drafts", // i18n: not text
    spam: "Spam", // i18n: not text
    trash: "Trash", // i18n: not text
    all: "All mail", // i18n: not text
};
const TITLES = {
    inbox: () => qsTr("Inbox"),
    starred: () => qsTr("Starred"),
    important: () => qsTr("Important"),
    sent: () => qsTr("Sent"),
    drafts: () => qsTr("Drafts"),
    spam: () => qsTr("Spam"),
    trash: () => qsTr("Trash"),
    all: () => qsTr("All mail"),
};

const ERRORS = {
    reauth: () => qsTr("Sign in again in Online Accounts"),
    mailOff: () => qsTr("Mail is off for this account in Online Accounts"),
    offline: () => qsTr("You're offline"),
    notFound: () => qsTr("It's no longer there"),
    invalid: () => qsTr("Gmail didn't accept it"),
    imap: () => qsTr("Gmail didn't answer"),
    smtp: () => qsTr("Gmail didn't take the message"),
    goa: () => qsTr("Online Accounts didn't answer"),
};

// The toast of each triage op: the done line, for one conversation and for several, and the failure's.
const DONE = {
    archive: (n) => (n > 1 ? qsTr("%n conversations: archived", "", n) : qsTr("Archived", "toast after the act")),
    unarchive: (n) =>
        n > 1 ? qsTr("%n conversations: moved to Inbox", "", n) : qsTr("Moved to Inbox", "toast after the act"),
    trash: (n) =>
        n > 1 ? qsTr("%n conversations: moved to Trash", "", n) : qsTr("Moved to Trash", "toast after the act"),
    untrash: (n) =>
        n > 1 ? qsTr("%n conversations: moved out of Trash", "", n) : qsTr("Moved out of Trash", "toast after the act"),
    spam: (n) =>
        n > 1 ? qsTr("%n conversations: marked as spam", "", n) : qsTr("Marked as spam", "toast after the act"),
    notSpam: (n) =>
        n > 1 ? qsTr("%n conversations: marked as not spam", "", n) : qsTr("Marked as not spam", "toast after the act"),
    read: (n) =>
        n > 1 ? qsTr("%n conversations: marked as read", "", n) : qsTr("Marked as read", "toast after the act"),
    unread: (n) =>
        n > 1 ? qsTr("%n conversations: marked as unread", "", n) : qsTr("Marked as unread", "toast after the act"),
    star: (n) => (n > 1 ? qsTr("%n conversations: starred", "", n) : qsTr("Starred", "toast after the act")),
    unstar: (n) =>
        n > 1 ? qsTr("%n conversations: star removed", "", n) : qsTr("Star removed", "toast after the act"),
    important: (n) =>
        n > 1
            ? qsTr("%n conversations: marked as important", "", n)
            : qsTr("Marked as important", "toast after the act"),
    notImportant: (n) =>
        n > 1
            ? qsTr("%n conversations: marked as not important", "", n)
            : qsTr("Marked as not important", "toast after the act"),
    label: (n) => (n > 1 ? qsTr("%n conversations: label added", "", n) : qsTr("Label added", "toast after the act")),
    unlabel: (n) =>
        n > 1 ? qsTr("%n conversations: label removed", "", n) : qsTr("Label removed", "toast after the act"),
};

const FAILED = {
    archive: () => qsTr("Couldn't archive"),
    unarchive: () => qsTr("Couldn't move to Inbox"),
    trash: () => qsTr("Couldn't move to Trash"),
    untrash: () => qsTr("Couldn't move out of Trash"),
    spam: () => qsTr("Couldn't mark as spam"),
    notSpam: () => qsTr("Couldn't mark as not spam"),
    read: () => qsTr("Couldn't mark as read"),
    unread: () => qsTr("Couldn't mark as unread"),
    star: () => qsTr("Couldn't star"),
    unstar: () => qsTr("Couldn't remove the star"),
    important: () => qsTr("Couldn't mark as important"),
    notImportant: () => qsTr("Couldn't mark as not important"),
    label: () => qsTr("Couldn't add the label"),
    unlabel: () => qsTr("Couldn't remove the label"),
};

// Boxes with their names in the island's terms; labels keep their own.
function boxes(list) {
    return list.map((b) => (ROLE_NAMES[b.role] ? Object.assign({}, b, { name: ROLE_NAMES[b.role] }) : b));
}

// A box's name as shown: a system box's in the interface's language, a label's own.
function title(box) {
    return TITLES[box.role] ? TITLES[box.role]() : box.name;
}

// `code` and the helper's message as one line for a toast or a callback.
function error(code, message) {
    return ERRORS[code] ? ERRORS[code]() : message || qsTr("Something went wrong");
}

function done(op, count) {
    return DONE[op] ? DONE[op](count) : qsTr("Done");
}

function failed(op) {
    return FAILED[op] ? FAILED[op]() : qsTr("Couldn't %1").arg(op);
}
