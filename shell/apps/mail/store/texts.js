// Mail's store words: the boxes' display names by role and the line an error code reads as.
.pragma library

const ROLE_NAMES = {
    inbox: "Inbox",
    starred: "Starred",
    important: "Important",
    sent: "Sent",
    drafts: "Drafts",
    spam: "Spam",
    trash: "Trash",
    all: "All mail",
};

const ERRORS = {
    reauth: "Sign in again in Online Accounts",
    mailOff: "Mail is off for this account in Online Accounts",
    offline: "You're offline",
    notFound: "It's no longer there",
    invalid: "Gmail didn't accept it",
    imap: "Gmail didn't answer",
    smtp: "Gmail didn't take the message",
    goa: "Online Accounts didn't answer",
};

// Boxes with their names in the island's terms; labels keep their own.
function boxes(list) {
    return list.map((b) => (ROLE_NAMES[b.role] ? Object.assign({}, b, { name: ROLE_NAMES[b.role] }) : b));
}

// `code` and the helper's message as one line for a toast or a callback.
function error(code, message) {
    return ERRORS[code] || message || "Something went wrong";
}
