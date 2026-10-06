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

// One peer tile: its offscreen description says "Audio" or "Video", plus
// ", Muted" (Slack writes it untranslated); the speaker's avatar box
// carries the active speaker class.
const huddlePerson = (tile, self) => {
    const id = tile.getAttribute("data-qa").slice("huddle_peer_tile_userId_".length);
    const note = tile.ownerDocument.getElementById(`${tile.id}-a11y_huddle_peer_tile_description`)?.textContent || "";
    return {
        id,
        name: nameOf(tile.getAttribute("aria-label") || ""),
        avatar: httpsOnly(tile.querySelector("img")?.src),
        speaking: !!tile.querySelector(".p-huddle_peer_tile__active_speaker"),
        muted: /Muted/.test(note) || !!tile.querySelector("[data-qa='huddle_mic_icon_unmute']"),
        me: id !== "" && id === self
    };
};

// Everyone shown (the sidebar shows three at most; the window, all), once.
const huddlePeople = team => {
    const tiles = huddleFindAll(HUDDLE.tile);
    learnNameFrame([...new Set(tiles.map(tile => tile.getAttribute("aria-label") || ""))].filter(Boolean));
    const self = huddleSelf(team);
    const seen = new Map();
    for (const tile of tiles) {
        const person = huddlePerson(tile, self);
        if (!seen.has(person.id))
            seen.set(person.id, person);
    }
    return Array.from(seen.values());
};

const huddleIsLive = () => !!(huddleFind(HUDDLE.controls) || huddleFind(HUDDLE.inHeader) || huddleFind(HUDDLE.window));

// The huddle as the shell reads it (SlackCalls.reportHuddle).
const huddleState = lastChannel => {
    const team = huddleTeam();
    const people = huddlePeople(team);
    const mic = huddleFind(HUDDLE.mic);
    const camera = huddleFind(HUDDLE.camera);
    const share = huddleFind(HUDDLE.share);
    const title = (huddleFind(HUDDLE.title)?.textContent || "").trim().replace(/^#/, "");
    return {
        live: true,
        team,
        channel: title || lastChannel,
        people,
        muted: mic ? !mic.classList.contains("p-huddle_sidebar_footer_buttons__button--mic-unmuted") : people.some(p => p.me && p.muted),
        video: !!camera && (camera.classList.contains("p-huddle_sidebar_footer_buttons--active") || camera.classList.contains("p-huddle_camera_button--toggled_on")),
        sharing: !!share && share.classList.contains("p-huddle_sidebar_footer_buttons__button--screen-share-active")
    };
};

// The invite: the sender, their picture, the channel ("#name" in the
// invite's sentence, in any language).
const huddleInviteOf = (el, id) => {
    const sender = el.querySelector(".p-huddle_invite__sender_name, .p-huddle_invite_window_text__primary_text");
    const text = el.querySelector(".p-huddle_invite__text, .p-huddle_invite_window_text")?.textContent || "";
    const channel = /#([^\s,.;:!?]+)/.exec(text);
    const img = el.querySelector(".p-huddle_invite__avatar img, .p-huddle_invite_window_avatar img, img");
    return {
        id,
        from: {
            name: (sender?.textContent || "").replace(/\s+\S+\s+#.*$/, "").trim(),
            avatar: httpsOnly(img?.src)
        },
        channel: channel ? channel[1] : "",
        team: huddleTeam()
    };
};
