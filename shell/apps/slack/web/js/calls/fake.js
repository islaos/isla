/*
 * Dev only (ISLA_SLACK_DEV=1): window.__isla.huddleTest(kind) plays a fake huddle.
 *
 * Kinds: live, speaking, muted, sharing (each starts the huddle if needed),
 * invite, invite-missed (the invite leaves unanswered), end, window (the
 * huddle window in a same-origin popup), close-window. The fake DOM
 * (fake-dom.js) mounts where Slack mounts its own (the sidebar's channel
 * list foot, the channel header, the page body), so huddle.js reports it
 * through its real path and the shell's SlackCalls follows. Nothing here
 * runs without state.dev.
 */
const fakeHuddle = {
    on: false,
    channel: "isla-test",
    speaking: false,
    muted: false,
    sharing: false,
    popup: null,
};

const fakePeople = () => {
    const self = huddleSelf(huddleTeam()) || "U0SELF";
    return [
        { id: self, name: "You", hue: 210, muted: fakeHuddle.muted, speaking: false },
        { id: "U0FAKEA", name: "Teammate A", hue: 150, muted: false, speaking: fakeHuddle.speaking },
        { id: "U0FAKEB", name: "Teammate B", hue: 20, muted: true, speaking: false },
    ];
};

const fakeNode = (doc, html) => {
    const box = doc.createElement("div");
    box.innerHTML = html;
    return box.firstElementChild;
};

// The header's in-huddle state: Slack swaps its start button for a leave
// button with the headphones and marks the container.
const fakeHeader = (on) => {
    const header = document.querySelector(HUDDLE.header);
    if (!header) return;
    header.classList.toggle("p-huddle_channel_header_button--in_huddle", on);
    const start = header.querySelector("[data-qa='huddle_channel_header_button__start_button']");
    if (start) start.style.display = on ? "none" : "";
    header.querySelector(".isla-fake-huddle")?.remove();
    if (on)
        header
            .querySelector("svg")
            ?.after(
                fakeNode(
                    document,
                    `<button class="c-button-unstyled c-icon_button c-icon_button--size_medium p-huddle_channel_header_button__leave_button p-huddle_channel_header_button__leave_button--polish isla-fake-huddle" data-qa="huddle_channel_header_button__leave_button" aria-label="Leave huddle" type="button">${FAKE_ICONS.headphones}</button>`
                )
            );
};

const fakeRender = () => {
    document.querySelector("[data-qa='huddle_sidebar_footer_container'].isla-fake-huddle")?.remove();
    fakeHeader(fakeHuddle.on);
    if (!fakeHuddle.on) return;
    const list = document.querySelector(".p-view_contents--sidebar .p-ia4_channel_list") || sidebar();
    list?.append(fakeNode(document, fakeFooter(fakeHuddle, fakePeople())));
    const doc = fakeHuddle.popup && !fakeHuddle.popup.closed ? fakeHuddle.popup.document : null;
    if (doc) {
        doc.querySelector(".p-huddle_window.isla-fake-huddle")?.remove();
        doc.body.append(fakeNode(doc, fakeWindow(fakeHuddle, fakePeople())));
    }
};

const fakeInviteNode = () => document.querySelector(".p-huddle_invite.isla-fake-huddle");

const fakeOpenWindow = () => {
    if (!fakeHuddle.popup || fakeHuddle.popup.closed)
        fakeHuddle.popup = window.open("about:blank", "isla-fake-huddle-window", "popup,width=520,height=680");
    fakeHuddle.on = true;
    fakeRender();
    // The shell may load the popup's blank page once more as it takes it.
    setTimeout(fakeRender, 600);
};

const FAKE_KINDS = {
    live() {
        fakeHuddle.on = true;
    },
    speaking() {
        fakeHuddle.on = true;
        fakeHuddle.speaking = !fakeHuddle.speaking;
    },
    muted() {
        fakeHuddle.on = true;
        fakeHuddle.muted = !fakeHuddle.muted;
    },
    sharing() {
        fakeHuddle.on = true;
        fakeHuddle.sharing = !fakeHuddle.sharing;
    },
    invite() {
        if (!fakeInviteNode())
            document.body.append(
                fakeNode(document, fakeInvite({ from: "Teammate A", channel: fakeHuddle.channel, hue: 150 }))
            );
    },
    "invite-missed"() {
        fakeInviteNode()?.remove();
    },
    end() {
        Object.assign(fakeHuddle, { on: false, speaking: false, muted: false, sharing: false });
        fakeInviteNode()?.remove();
        if (fakeHuddle.popup && !fakeHuddle.popup.closed) fakeHuddle.popup.close();
        fakeHuddle.popup = null;
    },
    window: fakeOpenWindow,
    "close-window"() {
        fakeHuddle.popup?.close();
        fakeHuddle.popup = null;
    },
};

const huddleTest = (kind) => {
    const run = FAKE_KINDS[kind];
    if (!run) return `kinds: ${Object.keys(FAKE_KINDS).join(", ")}`;
    run();
    if (kind !== "window") fakeRender();
    return kind;
};

if (state.dev) {
    cleanups.push(() => {
        FAKE_KINDS.end();
        fakeRender();
        for (const el of document.querySelectorAll(".isla-fake-huddle")) el.remove();
    });
}
