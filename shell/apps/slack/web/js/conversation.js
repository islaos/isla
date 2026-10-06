/*
 * The conversation's live parts: new reactions pop, the open thread is tagged, autocompletes sit over the composer.
 */
// Reactions: each message's chips are known by its ts and their emoji.
// A chip that appears on a message already known is new and gets
// .isla-pop (reactions.css) until its keyframe ends; a message met for
// the first time (loaded, scrolled in) brings its chips in quietly, and
// Slack re-rendering a list changes nothing. This runs in the observer's
// microtask, so a new chip never paints before its keyframe starts.
const reactionsSeen = new Map();

const reactionKey = chip => {
    const img = chip.querySelector("img");
    return img?.getAttribute("data-stringify-emoji") || img?.alt || chip.textContent.trim();
};

const markReactions = message => {
    const ts = message.getAttribute("data-msg-ts");
    const chips = Array.from(message.querySelectorAll(".c-reaction"));
    const keys = new Set(chips.map(reactionKey));
    const known = reactionsSeen.get(ts);
    reactionsSeen.set(ts, keys);
    if (!known)
        return;
    for (const chip of chips)
        if (!known.has(reactionKey(chip)) && !chip.classList.contains("isla-pop")) {
            chip.classList.add("isla-pop");
            chip.addEventListener("animationend", () => chip.classList.remove("isla-pop"), {
                once: true
            });
        }
};

const messagesIn = node => {
    const around = node.closest("[data-msg-ts]");
    return around ? [around] : Array.from(node.querySelectorAll("[data-msg-ts]"));
};

const reactionObserver = new MutationObserver(records => {
    const messages = new Set();
    for (const record of records)
        for (const node of record.addedNodes)
            if (node.nodeType === Node.ELEMENT_NODE)
                for (const message of messagesIn(node))
                    messages.add(message);
    messages.forEach(markReactions);
});
document.querySelectorAll("[data-msg-ts]").forEach(markReactions);
reactionObserver.observe(document.body, {
    childList: true,
    subtree: true
});
cleanups.push(() => reactionObserver.disconnect(), () => reactionsSeen.clear());

// The open thread: Slack marks no reply bar as the open one, so the bar
// under the message whose ts the thread sheet's root carries is tagged
// data-isla-open-thread (messages.css tints it). Called from sync().
const markOpenThread = () => {
    const ts = document.querySelector(".p-ia4_client .p-view_contents--secondary [data-msg-ts]")?.getAttribute("data-msg-ts") || "";
    const bar = ts ? document.querySelector(`.p-view_contents--primary [data-msg-ts="${CSS.escape(ts)}"] .c-message__reply_bar`) : null;
    for (const other of document.querySelectorAll("[data-isla-open-thread]"))
        if (other !== bar)
            other.removeAttribute("data-isla-open-thread");
    if (bar && !bar.hasAttribute("data-isla-open-thread"))
        bar.setAttribute("data-isla-open-thread", "");
};
cleanups.push(() => {
    for (const bar of document.querySelectorAll("[data-isla-open-thread]"))
        bar.removeAttribute("data-isla-open-thread");
});

// The composer's autocomplete: Slack floats it at the caret; the island
// gives it the composer's width, 8px above it, the way a menu opens from
// its field. Slack rewrites the popover's inline position when it
// re-measures, so the popover is watched while it shows (as avatar.js
// does for the user menu).
let pinnedList = null;
const listObserver = new MutationObserver(() => placeAutocomplete());
cleanups.push(() => listObserver.disconnect());

// The query being typed (@an, :fo, #de) gets the accent tint while its
// list shows. Slack wraps it in nothing, so the text from the trigger to
// the caret is a CSS highlight (autocomplete.css, ::highlight).
const queryRange = () => {
    const selection = document.getSelection();
    const node = selection.focusNode;
    if (!selection.isCollapsed || node?.nodeType !== Node.TEXT_NODE)
        return null;
    const before = node.data.slice(0, selection.focusOffset);
    const match = /[@:#][^\s@:#]*$/.exec(before);
    if (!match)
        return null;
    const range = new Range();
    range.setStart(node, match.index);
    range.setEnd(node, selection.focusOffset);
    return range;
};

const markQuery = open => {
    const range = open && CSS.highlights ? queryRange() : null;
    if (range)
        CSS.highlights.set("isla-query", new Highlight(range));
    else
        CSS.highlights?.delete("isla-query");
};
cleanups.push(() => CSS.highlights?.delete("isla-query"));

const placeAutocomplete = () => {
    const content = document.querySelector(".c-texty_autocomplete")?.closest(".c-popover__content") ?? null;
    const box = document.activeElement?.closest(".c-wysiwyg_container") ?? null;
    markQuery(!!content && !!box);
    if (!content || !box) {
        if (pinnedList) {
            listObserver.disconnect();
            pinnedList = null;
        }
        return;
    }
    if (pinnedList !== content) {
        listObserver.disconnect();
        listObserver.observe(content, {
            attributes: true,
            attributeFilter: ["style"]
        });
        pinnedList = content;
    }
    const field = box.getBoundingClientRect();
    const wanted = {
        left: `${Math.round(field.left)}px`,
        width: `${Math.round(field.width)}px`,
        top: "auto",
        bottom: `${Math.round(window.innerHeight - field.top + 8)}px`
    };
    pinStyles(content, wanted);
};
