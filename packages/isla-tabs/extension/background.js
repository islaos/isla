// Isla Tabs: tells the island which tabs play sound, and brings one to the front when the island asks.

const HOST = "org.islaos.tabs";
const RETRY_MS = 20000;

let port = null;
// The last tabs that sounded, newest first: a paused video is still one to
// go back to.
const KEPT = 5;
let heard = [];

// The page's address never leaves the browser, only its site does.
function siteOf(url) {
  try {
    return new URL(url).hostname.replace(/^www\./, "");
  } catch {
    return "";
  }
}

const sounds = (tab) => tab.audible === true && !tab.mutedInfo?.muted;

async function knownTabs() {
  const playing = (await chrome.tabs.query({ audible: true })).filter(sounds);
  const ids = playing.map((tab) => tab.id);
  const before = heard.filter((id) => !ids.includes(id));
  heard = [...ids, ...before].slice(0, Math.max(KEPT, ids.length));
  const paused = await Promise.all(heard.slice(ids.length).map((id) => chrome.tabs.get(id).catch(() => null)));
  return [...playing, ...paused.filter((tab) => tab !== null)];
}

async function report() {
  const tabs = (await knownTabs()).map((tab) => ({
    id: tab.id,
    title: tab.title ?? "",
    site: siteOf(tab.url),
    playing: sounds(tab),
  }));
  port?.postMessage({ type: "tabs", tabs });
}

// Wayland lets no app raise itself: the island raises the window, which it
// finds by the title this answers with.
async function focus(id) {
  const tab = await chrome.tabs.update(id, { active: true });
  await chrome.windows.update(tab.windowId, { focused: true });
  port?.postMessage({ type: "focused", id, title: tab.title ?? "" });
}

function connect() {
  port = chrome.runtime.connectNative(HOST);
  port.onMessage.addListener((message) => {
    if (message.type === "focus") focus(message.id).catch(report);
  });
  port.onDisconnect.addListener(() => {
    // Read, or Chrome logs it as unchecked: the host is not installed.
    void chrome.runtime.lastError;
    port = null;
    setTimeout(connect, RETRY_MS);
  });
  report();
}

chrome.tabs.onUpdated.addListener((id, change) => {
  if ("audible" in change || "mutedInfo" in change || "title" in change) report();
});
chrome.tabs.onRemoved.addListener(report);
// Wakes the worker when the browser starts.
chrome.runtime.onStartup.addListener(() => {});
chrome.runtime.onInstalled.addListener(() => {});

connect();
