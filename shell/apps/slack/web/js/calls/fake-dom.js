/*
 * Dev only: Slack's huddle DOM rebuilt from its bundles' class names, for huddleTest.
 *
 * The structure follows Slack's components (HuddleSidebarFooter, HuddleAVPane,
 * HuddlePeerTile, HuddleInvite, the huddle window's toolbar) so huddle.js
 * reads it through its real path and calls/*.css can be checked. Only
 * builders: fake.js mounts them, and only with state.dev.
 */
const fakeIcon = (name, path) =>
    `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20" width="20" height="20" data-h1j="true" data-qa="${name}" aria-hidden="true" style="--s: 20px;"><path fill="currentColor" d="${path}"></path></svg>`;
const FAKE_ICONS = {
    mic: fakeIcon(
        "microphone",
        "M10 2a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0V5a3 3 0 0 1 3-3m-5 7.5h1.5a3.5 3.5 0 0 0 7 0H15a5 5 0 0 1-4.25 4.94V17h-1.5v-2.56A5 5 0 0 1 5 9.5"
    ),
    video: fakeIcon("video", "M3 6a2 2 0 0 1 2-2h7a2 2 0 0 1 2 2v1.5l3-2v9l-3-2V14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"),
    screen: fakeIcon("screen-share", "M2 4h16v10H11v2h3v1.5H6V16h3v-2H2zm1.5 1.5v7h13v-7z"),
    smile: fakeIcon(
        "smile-o",
        "M10 2a8 8 0 1 1 0 16 8 8 0 0 1 0-16m-3 9.5a3.5 3.5 0 0 0 6 0zM7.5 7a1 1 0 1 0 0 2 1 1 0 0 0 0-2m5 0a1 1 0 1 0 0 2 1 1 0 0 0 0-2"
    ),
    user: fakeIcon(
        "add-user",
        "M8 3a3 3 0 1 1 0 6 3 3 0 0 1 0-6M2 16a6 6 0 0 1 12 0zm13-9h1.5v2h2v1.5h-2v2H15v-2h-2V9h2z"
    ),
    more: fakeIcon(
        "ellipsis-vertical-filled",
        "M10 3.5a1.5 1.5 0 1 1 0 3 1.5 1.5 0 0 1 0-3m0 5a1.5 1.5 0 1 1 0 3 1.5 1.5 0 0 1 0-3m0 5a1.5 1.5 0 1 1 0 3 1.5 1.5 0 0 1 0-3"
    ),
    window: fakeIcon("open-in-window", "M4 4h5v1.5H5.5v9h9V11H16v5H4zm7 0h5v5h-1.5V6.56l-5 5-1.06-1.06 5-5H11z"),
    headphones: fakeIcon(
        "headphones",
        "M10 2a8 8 0 0 1 8 8v5a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h1.5a6.5 6.5 0 0 0-13 0H5a2 2 0 0 1 2 2v3a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-5a8 8 0 0 1 8-8"
    ),
};

// A plain round picture as a data: image (no real person's avatar).
const fakeAvatar = (hue) =>
    `data:image/svg+xml,${encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 40"><rect width="40" height="40" fill="hsl(${hue} 45% 45%)"/><circle cx="20" cy="16" r="7" fill="hsl(${hue} 50% 75%)"/><rect x="8" y="26" width="24" height="16" rx="8" fill="hsl(${hue} 50% 75%)"/></svg>`)}`;

const fakeMicIcon = (muted) =>
    muted
        ? `<div class="p-huddle_mic_icon" data-qa="huddle_mic_icon_unmute">${FAKE_ICONS.mic}</div>`
        : `<div class="p-huddle_mic_icon" data-qa="huddle_mic_icon_mute">${FAKE_ICONS.mic}</div>`;

// HuddlePeerTile: p = {id, name, hue, speaking, muted}. Full size tiles
// (the window's) also carry the name overlay, compact ones (the bar's) not.
const fakeTile = (p, size) => {
    const tileId = `isla-fake-tile-${p.id}`;
    const box = `p-huddle_peer_tile__video_or_avatar_container${p.speaking ? " p-huddle_peer_tile__active_speaker" : ""}`;
    const overlay =
        p.muted || p.speaking
            ? `<div class="p-huddle_peer_tile__mic_overlay${p.speaking ? " p-huddle_peer_tile__overlay--active_speaker" : ""}">${fakeMicIcon(p.muted)}</div>`
            : "";
    const name =
        size > 40
            ? `<div class="p-huddle_peer_tile__name_overlay${p.muted ? "" : " p-huddle_peer_tile__name_overlay--unmuted"}"><span>${p.name}</span></div>`
            : "";
    return (
        `<div role="presentation" class="p-peer_tile_list__item"><div class="p-huddle_peer_tile" role="gridcell" id="${tileId}" tabindex="-1" aria-label="View ${p.name}'s profile" data-qa="huddle_peer_tile_userId_${p.id}">` +
        `<div class="${box}" style="width: ${size}px; height: ${size}px;"><div style="width: ${size}px; height: ${size}px;"><span class="c-base_icon__width_only_container"><img class="c-base_icon c-base_icon--image p-huddle_peer_tile__avatar" src="${fakeAvatar(p.hue)}" aria-hidden="true"></span></div></div>${overlay}${name}</div>` +
        `<div id="${tileId}-a11y_huddle_peer_tile_description" class="offscreen">${p.muted ? "Audio, Muted" : "Audio"}</div></div>`
    );
};

const fakeFooterButton = (classes, qa, icon) =>
    `<button class="c-button-unstyled c-icon_button c-icon_button--size_medium p-huddle_sidebar_footer_buttons__button p-huddle_sidebar_footer_buttons__button--small ${classes}" type="button" tabindex="-1"${qa ? ` data-qa="${qa}"` : ""} aria-label="${qa || "button"}">${icon}</button>`;

// HuddleSidebarFooter while live: the AV pane (header, tiles) and the buttons.
const fakeFooter = (o, people) =>
    `<div data-qa="huddle_sidebar_footer_container" class="p-huddle_sidebar_footer isla-fake-huddle"><div role="presentation" class="p-huddle_sidebar_footer" data-qa="huddle_sidebar_footer">` +
    `<div class="p-huddle_sidebar_footer__container p-huddle_sidebar_footer__container--no_survey"><div class="p-huddle_sidebar_footer__controls p-huddle_sidebar_footer__controls_w_topic" role="presentation" data-qa="huddle_sidebar_footer__controls"><div class="p-huddle_sidebar_footer__popover_container">` +
    `<div class="p-huddle_sidebar_footer__popover_trigger_container"><div class="p-huddle_av_pane"><div class="p-huddle_av_pane__measure p-huddle_av_pane__container" data-qa="huddle_av_pane__container" role="presentation">` +
    `<div class="p-huddle_miniplayer_header p-huddle_miniplayer_header--has-troubleshooting" data-qa="mini-player-header"><div class="p-huddle_miniplayer_header__left"><button class="c-button-unstyled p-huddle_miniplayer_header--troubleshooting" aria-label="Troubleshooting panel">${FAKE_ICONS.headphones}</button>` +
    `<div class="p-huddle_details"><button class="c-button-unstyled p-huddle_details__channel_name" data-qa="huddle_details_title" aria-label="Huddle"><span>${o.channel}</span></button></div></div>` +
    `<div class="p-huddle_miniplayer_header__right"><button class="c-button-unstyled c-icon_button p-huddle_open_window_button p-huddle_open_window_button--overrides" data-qa="mini_player_open_in_new_window_button" aria-label="Open huddle window">${FAKE_ICONS.window}</button></div></div>` +
    `<div class="full_width" aria-label="Gallery"><div class="p-huddle_av_pane__content_container full_width"><div class="p-huddle_av_pane__background"></div><div class="p-huddle_av_pane__tiles"><div class="p-peer_tile_list" role="group">${people.map((p) => fakeTile(p, 40)).join("")}</div></div></div></div>` +
    `</div></div></div>` +
    `<div class="p-huddle_sidebar_footer_buttons__outer"><div class="p-huddle_sidebar_footer_buttons__inner"><div class="display_flex p-huddle_sidebar_footer_buttons__controls--canvas_exp">` +
    fakeFooterButton(
        `p-huddle_sidebar_footer_buttons__button--mic p-huddle_sidebar_footer_buttons__button--no_label${o.muted ? "" : " p-huddle_sidebar_footer_buttons__button--mic-unmuted"}`,
        "huddle_sidebar_footer_mute_button",
        fakeMicIcon(o.muted)
    ) +
    fakeFooterButton("", "huddle_camera_button", FAKE_ICONS.video) +
    fakeFooterButton(
        `p-huddle_sidebar_footer_buttons__button--screen-share${o.sharing ? " p-huddle_sidebar_footer_buttons__button--screen-share-active" : ""}`,
        "huddle_screen_share_button",
        FAKE_ICONS.screen
    ) +
    fakeFooterButton("p-huddle_sidebar_footer_buttons__button--emoji", "", FAKE_ICONS.smile) +
    fakeFooterButton("", "more_actions_menu", FAKE_ICONS.more) +
    `</div><div class="p-huddle_toggle_button__toggle_container"><div class="p-huddle_toggle_button__tooltip_toggle_container"><button class="c-button c-button--danger c-button--small p-huddle_toggle_button--leave_button" id="huddle_mini_player_leave_button" data-qa="huddle_mini_player_leave_button" type="button">Leave</button></div></div></div></div>` +
    `</div></div></div></div></div>`;

// HuddleInvite, the in-page invite.
const fakeInvite = (o) =>
    `<div class="p-huddle_invite isla-fake-huddle"><div class="p-huddle_invite__content"><div class="p-huddle_invite__message">` +
    `<div class="p-huddle_invite__avatar_container"><span class="c-base_icon__width_only_container"><img class="c-base_icon c-base_icon--image p-huddle_invite__avatar" src="${fakeAvatar(o.hue)}" aria-hidden="true"></span></div>` +
    `<div class="p-huddle_invite__text" id="isla-fake-invite-text"><span class="p-huddle_invite__sender_name">${o.from}</span> is inviting you to a huddle in #${o.channel}</div></div>` +
    `<div class="p-huddle_invite__buttons" role="group" aria-labelledby="isla-fake-invite-text"><button class="c-button c-button--outline c-button--medium p-huddle_invite__button" data-qa="huddle_invite_declined" type="button"><span class="p-huddle_invite__label">Decline</span></button>` +
    `<button class="c-button c-button--primary c-button--medium p-huddle_invite__button p-huddle_invite__button--accept" data-qa="huddle_invite_join" aria-label="Join" type="button"><span class="p-huddle_invite__label p-huddle_invite__label--join">Join</span></button></div></div></div>`;

const fakeToolbarButton = (icon, qa) =>
    `<button class="c-button-unstyled c-icon_button" type="button"${qa ? ` data-qa="${qa}"` : ""}>${icon}</button>`;

// The huddle window (Slack renders it into its popup): title bar, the
// people grid, the toolbar.
const fakeWindow = (o, people) =>
    `<div class="p-huddle_window isla-fake-huddle"><div class="p-huddle_window_titlebar p-huddle_window_titlebar--browser"><div class="p-huddle_window_titlebar__box p-huddle_window_titlebar__title_container">` +
    `<span class="p-huddle_window_titlebar_title_icon">${FAKE_ICONS.headphones}</span><div class="p-huddle_window_titlebar__title" data-qa="huddle_window_titlebar_title">#${o.channel}</div><div class="p-huddle_window_titlebar__subtitle" data-qa="huddle_window_titlebar_subtitle">${people.length} people</div></div>` +
    `<div class="p-huddle_window_titlebar__box p-huddle_window_titlebar__control_container">${fakeToolbarButton(FAKE_ICONS.user)}${fakeToolbarButton(FAKE_ICONS.more)}</div></div>` +
    `<div class="p-huddle_window__content_container"><div class="p-huddle_grid_component" data-qa="huddle_grid_component">${people.map((p) => fakeTile(p, 84)).join("")}</div></div>` +
    `<div class="p-huddle_window__mva_toolbar_footer"><div class="p-huddle_toolbar__container--expanded_mode" aria-label="Huddles actions"><div data-qa="huddle_toolbar_buttons_center">` +
    `${fakeToolbarButton(FAKE_ICONS.mic, "huddle-toolbar-mic-popover-button")}${fakeToolbarButton(FAKE_ICONS.video, "huddle-toolbar-camera-popover-button")}${fakeToolbarButton(FAKE_ICONS.screen, "huddle_toolbar_screenshare_button")}${fakeToolbarButton(FAKE_ICONS.smile, "huddle_toolbar_emoji_menu_button")}${fakeToolbarButton(FAKE_ICONS.more, "huddle_toolbar_menu_button")}` +
    `<button class="c-button c-button--danger" type="button" data-qa="huddle_toolbar__leave_button">${FAKE_ICONS.headphones}<span>Leave</span></button></div></div></div></div>`;
