// Mail's outward requests: sending a reply or forward, saving and opening attachments, and the To field's address suggestions.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.demo
import "disguise.js" as Disguise
import "texts.js" as Texts

// Demo mode sends nothing (the screen shows invented addresses) and
// suggests invented people. An attachment opens from the cache folder
// with ISLA_XDG_OPEN (the sandbox's logging stand-in) or xdg-open.
QtObject {
    id: out

    required property var core
    required property var store

    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/isla/mail-attachments" // i18n: not text
    readonly property string opener: Quickshell.env("ISLA_XDG_OPEN") || "xdg-open" // i18n: not text

    // `draft`: {mode, source, to, cc, bcc, subject, text}.
    function send(draft, cb) {
        if (Demo.active)
            return cb && cb(false, qsTrId("mail.mailOut.notSentDemoModeIs"));
        core.request("send", Object.assign({
            account: store.account
        }, draft), (ok, r, message) => {
            if (ok)
                store.sent();
            if (cb)
                cb(ok, ok ? "" : Texts.error(r, message));
        });
    }

    function attachment(messageId, index, dir, cb) {
        const args = {
            account: store.account,
            message: messageId,
            index: index
        };
        if (dir)
            args.dir = dir;
        core.request("attachment", args, (ok, r, message) => cb(ok, ok ? r.path : Texts.error(r, message)));
    }

    // cb(ok, path or the error line); saved in Downloads.
    function saveAttachment(messageId, index, cb) {
        attachment(messageId, index, "", (ok, result) => cb && cb(ok, result));
    }

    function openAttachment(messageId, index) {
        attachment(messageId, index, cacheDir, (ok, result) => {
            if (ok)
                AppLaunch.run([out.opener, result]);
            else
                store.toast(qsTrId("mail.mailOut.couldntOpenTheAttachment").arg(result), null);
        });
    }

    function contacts(query, cb) {
        core.request("contacts", {
            account: store.account,
            query: query
        }, (ok, r) => cb && cb(ok ? (Demo.active ? Disguise.contacts(r) : r) : []));
    }
}
