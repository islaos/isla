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
        me: id !== "" && id === self,
    };
};

// Everyone shown (the sidebar shows three at most; the window, all), once.
const huddlePeople = (team) => {
    const tiles = huddleFindAll(HUDDLE.tile);
    learnNameFrame([...new Set(tiles.map((tile) => tile.getAttribute("aria-label") || ""))].filter(Boolean));
    const self = huddleSelf(team);
    const seen = new Map();
    for (const tile of tiles) {
        const person = huddlePerson(tile, self);
        if (!seen.has(person.id)) seen.set(person.id, person);
    }
    return Array.from(seen.values());
};

const huddleIsLive = () => !!(huddleFind(HUDDLE.controls) || huddleFind(HUDDLE.inHeader) || huddleFind(HUDDLE.window));

// The huddle as the shell reads it (SlackCalls.reportHuddle).
const huddleState = (lastChannel) => {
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
        muted: mic
            ? !mic.classList.contains("p-huddle_sidebar_footer_buttons__button--mic-unmuted")
            : people.some((p) => p.me && p.muted),
        video:
            !!camera &&
            (camera.classList.contains("p-huddle_sidebar_footer_buttons--active") ||
                camera.classList.contains("p-huddle_camera_button--toggled_on")),
        sharing: !!share && share.classList.contains("p-huddle_sidebar_footer_buttons__button--screen-share-active"),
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
            avatar: httpsOnly(img?.src),
        },
        channel: channel ? channel[1] : "",
        team: huddleTeam(),
    };
};
