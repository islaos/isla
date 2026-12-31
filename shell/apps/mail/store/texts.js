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
    inbox: () => qsTrId("mail.texts.inbox"),
    starred: () => qsTrId("mail.texts.starred"),
    important: () => qsTrId("mail.texts.important"),
    sent: () => qsTrId("mail.texts.sent"),
    drafts: () => qsTrId("mail.texts.drafts"),
    spam: () => qsTrId("mail.texts.spam"),
    trash: () => qsTrId("mail.texts.trash"),
    all: () => qsTrId("mail.texts.allMail"),
};

const ERRORS = {
    reauth: () => qsTrId("mail.texts.signInAgainInOnline"),
    mailOff: () => qsTrId("mail.texts.mailIsOffForThis"),
    offline: () => qsTrId("mail.texts.youreOffline"),
    notFound: () => qsTrId("mail.texts.itsNoLongerThere"),
    invalid: () => qsTrId("mail.texts.gmailDidntAcceptIt"),
    imap: () => qsTrId("mail.texts.gmailDidntAnswer"),
    smtp: () => qsTrId("mail.texts.gmailDidntTakeTheMessage"),
    goa: () => qsTrId("mail.texts.onlineAccountsDidntAnswer"),
};

// The toast of each triage op: the done line, for one conversation and for several, and the failure's.
const DONE = {
    archive: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsArchived", n) : qsTrId("mail.texts.archived")),
    unarchive: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsMovedToInbox", n) : qsTrId("mail.texts.movedToInbox")),
    trash: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsMovedToTrash", n) : qsTrId("mail.texts.movedToTrash")),
    untrash: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsMovedOutOf", n) : qsTrId("mail.texts.movedOutOfTrash")),
    spam: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsMarkedAsSpam", n) : qsTrId("mail.texts.markedAsSpam")),
    notSpam: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsMarkedAsNot", n) : qsTrId("mail.texts.markedAsNotSpam")),
    read: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsMarkedAsRead", n) : qsTrId("mail.texts.markedAsRead")),
    unread: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsMarkedAsUnread", n) : qsTrId("mail.texts.markedAsUnread")),
    star: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsStarred", n) : qsTrId("mail.texts.starredToastAfterAct")),
    unstar: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsStarRemoved", n) : qsTrId("mail.texts.starRemoved")),
    important: (n) =>
        n > 1 ? qsTrId("mail.texts.nConversationsMarkedAsImportant", n) : qsTrId("mail.texts.markedAsImportant"),
    notImportant: (n) =>
        n > 1 ? qsTrId("mail.texts.nConversationsMarkedAsNotImportant", n) : qsTrId("mail.texts.markedAsNotImportant"),
    label: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsLabelAdded", n) : qsTrId("mail.texts.labelAdded")),
    unlabel: (n) => (n > 1 ? qsTrId("mail.texts.nConversationsLabelRemoved", n) : qsTrId("mail.texts.labelRemoved")),
};

const FAILED = {
    archive: () => qsTrId("mail.texts.couldntArchive"),
    unarchive: () => qsTrId("mail.texts.couldntMoveToInbox"),
    trash: () => qsTrId("mail.texts.couldntMoveToTrash"),
    untrash: () => qsTrId("mail.texts.couldntMoveOutOfTrash"),
    spam: () => qsTrId("mail.texts.couldntMarkAsSpam"),
    notSpam: () => qsTrId("mail.texts.couldntMarkAsNotSpam"),
    read: () => qsTrId("mail.texts.couldntMarkAsRead"),
    unread: () => qsTrId("mail.texts.couldntMarkAsUnread"),
    star: () => qsTrId("mail.texts.couldntStar"),
    unstar: () => qsTrId("mail.texts.couldntRemoveTheStar"),
    important: () => qsTrId("mail.texts.couldntMarkAsImportant"),
    notImportant: () => qsTrId("mail.texts.couldntMarkAsNotImportant"),
    label: () => qsTrId("mail.texts.couldntAddTheLabel"),
    unlabel: () => qsTrId("mail.texts.couldntRemoveTheLabel"),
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
    return ERRORS[code] ? ERRORS[code]() : message || qsTrId("mail.texts.somethingWentWrong");
}

function done(op, count) {
    return DONE[op] ? DONE[op](count) : qsTrId("mail.texts.done");
}

function failed(op) {
    return FAILED[op] ? FAILED[op]() : qsTrId("mail.texts.couldnt").arg(op);
}
