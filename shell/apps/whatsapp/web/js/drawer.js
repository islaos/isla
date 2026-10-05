/* The drawer: folds the chat list card away, with its toggle button and unread total. */
const setFolded = folded => {
    root.classList.toggle("isla-folded", folded);
    window.__islaFolded = folded;
    console.info(`isla:folded:${folded ? 1 : 0}`);
    // Focus must not stay in a list that just went away. The folded list
    // goes back to its top, where the recent chats the header shows are
    // the rows it renders.
    if (folded && !root.classList.contains("isla-palette")) {
        if (listColumn()?.contains(document.activeElement))
            focusComposer();
        pane()?.scrollTo(0, 0);
    }
    sync();
    schedule();
};

// Only a fold the user asked for slides; restoring the state on load or
// closing the switcher over a folded list just snaps.
let slideTimer = 0;
const toggleFolded = () => {
    root.classList.add("isla-sliding");
    clearTimeout(slideTimer);
    slideTimer = setTimeout(() => root.classList.remove("isla-sliding"), 300);
    setFolded(!root.classList.contains("isla-folded"));
};

const toggleButton = () => {
    const button = document.createElement("button");
    button.id = "isla-drawer-toggle";
    button.type = "button";
    button.innerHTML = ICON_SIDEBAR + '<span class="isla-badge" hidden></span>';
    button.addEventListener("click", event => {
        event.stopPropagation();
        toggleFolded();
    });
    return button;
};

// WhatsApp keeps the total of unread chats in the title: "(3) WhatsApp".
const unreadTotal = () => {
    const m = /^\((\d+)\)/.exec(document.title);
    return m ? Number(m[1]) : 0;
};
