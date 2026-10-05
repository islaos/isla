/* Back and Forward through the chats opened before, like a browser's history. */
// WhatsApp's URL never changes, so the page's own history has nothing
// to walk. The island keeps one: the chats opened, by the name their
// header shows (the name their row in the list shows too).
const HISTORY_LIMIT = 50;
const backStack = [];
const forwardStack = [];
// The chat open now, or the last one while none is (closed with Esc).
let currentChat = "";
// Back or Forward is opening a chat: that is no new step.
let walking = false;

const openChatName = () => chatHeader()?.querySelector("[data-testid=conversation-info-header-chat-title]")?.textContent.trim() || "";

// Every chat opened, however (a click, the switcher, the recents, a
// notification), is a step.
const trackChat = () => {
    const name = openChatName();
    if (walking || !name || name === currentChat)
        return;
    if (currentChat) {
        backStack.push(currentChat);
        if (backStack.length > HISTORY_LIMIT)
            backStack.shift();
    }
    forwardStack.length = 0;
    currentChat = name;
};

// Resolves with test()'s first truthy value, or a falsy one after ms.
const waitFor = (test, ms) => new Promise(resolve => {
    const end = Date.now() + ms;
    const tick = () => {
        const value = test();
        if (value || Date.now() > end)
            resolve(value);
        else
            setTimeout(tick, 50);
    };
    tick();
});

const rowNamed = name => chatRows().find(row => rowName(row) === name);

// Opens the chat by its row, the way a click does. The list is
// virtual (only the rows around the scroll position exist) and may be
// filtered, so a chat without a row is found through WhatsApp's
// search, as the switcher does, out of sight.
const openChat = async name => {
    const opened = () => openChatName() === name;
    const listed = !searchInput()?.value && rowNamed(name);
    if (listed) {
        openRow(listed);
        return await waitFor(opened, 1500);
    }
    setSearch(name);
    const found = await waitFor(() => rowNamed(name), 3000);
    if (found)
        openRow(found);
    const ok = !!found && await waitFor(opened, 1500);
    clearSearch();
    return ok;
};

// direction -1 is Back, 1 is Forward. A chat that no longer opens
// (left, deleted, renamed) drops out and the next one is tried.
const walk = async direction => {
    if (walking)
        return;
    walking = true;
    try {
        closePalette(false);
        // With no chat open, Back first reopens the last one.
        if (direction < 0 && !openChatName() && currentChat) {
            await openChat(currentChat);
            return;
        }
        const from = direction < 0 ? backStack : forwardStack;
        const to = direction < 0 ? forwardStack : backStack;
        while (from.length > 0) {
            const name = from.pop();
            if (await openChat(name)) {
                if (currentChat)
                    to.push(currentChat);
                currentChat = name;
                return;
            }
        }
    } finally {
        walking = false;
    }
};

const back = () => walk(-1);
const forward = () => walk(1);
