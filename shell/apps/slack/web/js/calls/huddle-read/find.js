/*
 * Slack's huddle DOM, read: where it mounts, who is in the call, the invite.
 *
 * Every hook below was read from Slack's own bundles (BEM classes and
 * data-qa values); the live huddle DOM was never seen while joined, so
 * whatever is missing reads as "not in a huddle". The
 * huddle can live in the page (the sidebar foot, the channel header) and
 * in Slack's own windows (window.open, same origin: the huddle window, an
 * invite window), so every lookup runs over all of those documents.
 */
const HUDDLE = {
    controls: "[data-qa='huddle_sidebar_footer__controls']:not(.p-huddle_sidebar_footer__controls--loading)",
    footer: "[data-qa='huddle_sidebar_footer_container']",
    header: ".p-huddle_channel_header_button__container",
    inHeader: ".p-huddle_channel_header_button--in_huddle",
    window: ".p-huddle_window",
    title: "[data-qa='huddle_details_title'], [data-qa='huddle_window_titlebar_title']",
    clock: ".p-huddle_miniplayer_header__right, .p-huddle_window_titlebar__control_container",
    tile: ".p-huddle_peer_tile[data-qa^='huddle_peer_tile_userId_']",
    mic: "[data-qa='huddle_sidebar_footer_mute_button']",
    camera: "[data-qa='huddle_camera_button']",
    share: "[data-qa='huddle_screen_share_button']",
    leave: "[data-qa='huddle_mini_player_leave_button'], [data-qa='huddle_channel_header_button__leave_button'], [data-qa='huddle_toolbar__leave_button']",
    invite: ".p-huddle_invite, .p-huddle_invite_window",
    join: "[data-qa='huddle_invite_join'], [data-qa='huddle_invite_window_content_join_button'], [data-qa='huddle_invite_window_with_preview_content_join_button']",
    decline: "[data-qa='huddle_invite_declined'], .p-huddle_invite_window_content__button_with_label_container:first-child > .p-huddle_invite_window_content__button"
};

// Slack's windows opened from this page (window.open is wrapped in
// huddle.js); closed ones drop out on the next read.
const huddleWindows = new Set();

const huddleDocs = () => {
    const docs = [document];
    for (const win of huddleWindows) {
        let doc = null;
        try {
            doc = win.closed ? null : win.document;
        } catch (e) {
            doc = null;
        }
        if (doc && doc.documentElement)
            docs.push(doc);
        else if (win.closed)
            huddleWindows.delete(win);
    }
    return docs;
};

const huddleFind = selector => {
    for (const doc of huddleDocs()) {
        const el = doc.querySelector(selector);
        if (el)
            return el;
    }
    return null;
};

const huddleFindAll = selector => huddleDocs().flatMap(doc => Array.from(doc.querySelectorAll(selector)));

const httpsOnly = url => /^https:\/\//.test(url || "") ? url : "";

const huddleTeam = () => {
    const m = /^\/client\/([TE][A-Z0-9]+)/.exec(location.pathname);
    if (m)
        return m[1];
    const active = teamItems().find(item => item.getAttribute("data-team-active") === "true");
    return active?.getAttribute("data-team") || "";
};

// Your own user id in a workspace, from Slack's saved client config.
const huddleSelf = team => {
    try {
        const config = JSON.parse(localStorage.getItem("localConfig_v2") || "null");
        return config?.teams?.[team]?.user_id || "";
    } catch (e) {
        return "";
    }
};

// A tile's label is Slack's translated "View <name>'s profile". With two
// labels or more the words around the name are what they share (cut at
// word edges, so two names starting alike keep their letters); that frame
// is kept and used for a lone tile too.
let nameFrame = null;

const learnNameFrame = labels => {
    const [a, b] = labels;
    if (!a || !b || a === b)
        return;
    let start = 0;
    while (start < a.length && a[start] === b[start])
        start++;
    let end = 0;
    while (end < a.length - start && end < b.length - start && a[a.length - 1 - end] === b[b.length - 1 - end])
        end++;
    const prefix = a.slice(0, start);
    nameFrame = {
        prefix: prefix.endsWith(" ") ? prefix : prefix.slice(0, prefix.lastIndexOf(" ") + 1),
        suffix: a.slice(a.length - end).replace(/^[\p{L}\p{N}]+/u, "")
    };
};

const nameOf = label => {
    if (nameFrame && label.startsWith(nameFrame.prefix) && label.endsWith(nameFrame.suffix))
        return label.slice(nameFrame.prefix.length, label.length - nameFrame.suffix.length).trim();
    return "";
};
