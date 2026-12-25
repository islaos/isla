/* Banner replies: the chat a notification came from, and the reply sent the way WhatsApp's own notification quick reply sends it. */
// The page side of the island's replies (WebApp's PageReplies, see
// SlackReply.qml for the contract). WhatsApp tags a message notification
// with the message id ("<fromMe>_<chat jid>_<id>[_<participant>]") or the
// chat's jid, so the chat comes from the tag alone. Sending is what
// WhatsApp Web's own notification banner does for a quick reply
// (WAWebBaseNotificationBanner.quickReply): sendTextMsgToChat on the chat,
// through WhatsApp's module registry, without opening the chat or touching
// what is on screen. Status and channel updates cannot be answered.
const replyModule = (name) => {
    try {
        return window.require(name);
    } catch (e) {
        return null;
    }
};

const replyChat = (jid) => {
    if (typeof jid !== "string" || !/^[^_\s]+@(c\.us|g\.us|lid|s\.whatsapp\.net)$/.test(jid)) return null;
    const chat = replyModule("WAWebChatCollection")?.ChatCollection.get(jid);
    return chat && chat.isReadOnly !== true ? chat : null;
};

window.__islaReply = {
    target(tag) {
        const text = String(tag);
        const m = /^(?:true|false)_([^_]+@[a-z.]+)_/.exec(text);
        const jid = m ? m[1] : text;
        return replyChat(jid) ? jid : "";
    },
    send(target, text, id) {
        const done = (ok) => console.log(`isla:reply:${id}:${ok ? "ok" : "fail"}`);
        const chat = replyChat(target);
        const send = replyModule("WAWebSendTextMsgChatAction")?.sendTextMsgToChat;
        if (!chat || !send || typeof text !== "string" || text.trim() === "") {
            done(false);
            return;
        }
        send(chat, text).then(
            (result) => done(result != null && (result.messageSendResult ?? "OK") === "OK"),
            () => done(false)
        );
    },
};
