/*
 * The top bar avatar: your picture and presence, and Slack's user menu placed under it.
 */
const initials = (name) => {
    const words = name
        .replace(/[^\p{L}\p{N}\s]/gu, "")
        .trim()
        .split(/\s+/)
        .filter(Boolean);
    return ((words[0]?.[0] || "") + (words[1]?.[0] || "")).toUpperCase() || "?";
};

const presenceOf = (el) => {
    const dot = el?.querySelector(".c-presence");
    if (!dot) return "";
    if (dot.matches("[class*='c-presence--active']")) return "active";
    return "away";
};

// The picture (or initials) of Slack's own user button.
const syncPicture = (avatar, user) => {
    const img = user?.querySelector("img");
    const src = img && img.complete && img.naturalWidth > 0 ? img.currentSrc || img.src : "";
    const current = avatar.firstElementChild;
    if (src) {
        if (current?.tagName !== "IMG" || current.src !== src) {
            const picture = document.createElement("img");
            picture.src = src;
            picture.alt = "";
            picture.draggable = false;
            avatar.replaceChildren(picture);
        }
        return;
    }
    const label = user?.getAttribute("aria-label") || "";
    const letters = initials(label.replace(/^[^:]*:\s*/, ""));
    if (current?.className !== "isla-initials" || current.textContent !== letters) {
        const span = document.createElement("span");
        span.className = "isla-initials";
        span.textContent = letters;
        avatar.replaceChildren(span);
    }
};

const syncAvatar = (avatar) => {
    const user = userButton();
    syncPicture(avatar, user);
    const presence = presenceOf(user);
    if (avatar.dataset.presence !== presence) avatar.dataset.presence = presence;
    const label = user?.getAttribute("aria-label") || "";
    const title = label ? `${label} (status and notifications)` : "Status and notifications";
    if (avatar.title !== title) {
        avatar.title = title;
        avatar.setAttribute("aria-label", title);
    }
};

// Slack anchors its user menu to the tab rail's avatar; opened from the
// island's avatar it moves under that one. Slack rewrites the popover's
// inline position when it re-measures, so the popover is watched while
// it is open and put back each time. The avatar keeps its focus ring
// (aria-expanded) while the menu is open.
let placed = null;
const placeObserver = new MutationObserver(() => placeUserMenu());
cleanups.push(() => placeObserver.disconnect());

const markExpanded = (avatar, open) => {
    if (avatar && avatar.getAttribute("aria-expanded") !== String(open))
        avatar.setAttribute("aria-expanded", String(open));
};

const pinMenu = (content, avatar) => {
    const anchor = avatar.getBoundingClientRect();
    const width = content.getBoundingClientRect().width;
    const left = `${Math.round(Math.max(8, Math.min(window.innerWidth - width - 8, anchor.right - width)))}px`;
    const top = Math.round(anchor.bottom + 6);
    const wanted = {
        left,
        top: `${top}px`,
        bottom: "auto",
        "max-height": `${Math.round(window.innerHeight - top - 8)}px`,
        "overflow-y": "auto",
    };
    pinStyles(content, wanted);
};

const placeUserMenu = () => {
    const item = statusItem();
    const avatar = document.getElementById("isla-avatar");
    const content = item?.closest(".c-popover__content, .ReactModal__Content") ?? null;
    if (!item) menuFromAvatar = false;
    const open = menuFromAvatar && !!avatar && !!content;
    markExpanded(avatar, open);
    if (!open) {
        if (placed) {
            placeObserver.disconnect();
            placed = null;
        }
        return;
    }
    if (placed !== content) {
        placeObserver.disconnect();
        placeObserver.observe(content, {
            attributes: true,
            attributeFilter: ["style"],
        });
        placed = content;
    }
    pinMenu(content, avatar);
};
