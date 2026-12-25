/* Names the now playing page's tabs (queue, lyrics, related, comments) on the tabs themselves, for the stylesheet. */

// The tabs carry no hint of what they hold, only their (translated)
// titles; the player page's own `tabs` list (the watch-next response's
// tab renderers, in the same order) does: the queue renders a
// musicQueueRenderer, lyrics and related browse to pages of their type,
// and comments load a section list in place. Each tab gets
// `data-isla-tab` so now-playing.css can drop the comments tab. Marked
// after every store change (the list changes with the track), on the
// next frame, once Polymer has rendered the tabs. Uses store.js's
// watchStore and the app's core.js `cleanups`.

const tabKind = (renderer) => {
    const page =
        renderer?.endpoint?.browseEndpoint?.browseEndpointContextSupportedConfigs?.browseEndpointContextMusicConfig
            ?.pageType ?? "";
    if (renderer?.content?.musicQueueRenderer) return "queue";
    if (page.endsWith("_LYRICS")) return "lyrics";
    if (page.endsWith("_RELATED")) return "related";
    return renderer?.content?.sectionListRenderer ? "comments" : "other";
};

const markTabs = () => {
    const page = document.querySelector("ytmusic-player-page");
    const renderers = (page?.inst?.tabs ?? []).map((tab) => tab.tabRenderer);
    const tabs = page?.querySelectorAll("tp-yt-paper-tab") ?? [];
    tabs.forEach((tab, i) => {
        const kind = tabKind(renderers[i]);
        if (tab.dataset.islaTab !== kind) tab.dataset.islaTab = kind;
    });
};

let tabsFrame = 0;

watchStore(() => {
    cancelAnimationFrame(tabsFrame);
    tabsFrame = requestAnimationFrame(markTabs);
});
cleanups.push(() => {
    cancelAnimationFrame(tabsFrame);
    document
        .querySelectorAll("ytmusic-player-page tp-yt-paper-tab[data-isla-tab]")
        .forEach((tab) => delete tab.dataset.islaTab);
});
