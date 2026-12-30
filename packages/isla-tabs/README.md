# Isla Tabs

The browser extension that tells the island which tabs play, and the host that connects the two.

A browser has one MPRIS player however many tabs play, and it never says which tab it is. The extension lists them and brings one to the front when it is clicked in the island. Without it, a click only raises the browser's window.

- `extension/` runs in the browser. It sends each playing tab's title and site, never its address.
- `host.py` is the native messaging host the browser starts for each profile. It relays JSON to `$XDG_RUNTIME_DIR/isla-tabs.sock`, where [`BrowserTabs.qml`](../../shell/services/system/media/sources/BrowserTabs.qml) listens, and connects again when the island restarts.
- `pack.py` signs the extension at build time. The id comes from its key, so changing the seed changes the id in `default.nix`.

## Install

On NixOS, `modules.isla.browserTabs.enable = true` installs it in Chrome and Chromium through a policy. It is off by default. Elsewhere:

1. Build it: `nix build .#isla-tabs`.
2. Copy `native-messaging-hosts/org.islaos.tabs.json` to `~/.config/google-chrome/NativeMessagingHosts/`.
3. In `chrome://extensions`, turn on Developer mode and load a copy of the `extension` folder.

Raise the version in `extension/manifest.json` with every change to the extension, or browsers that have it keep the old one.

<!-- pages:start -->

## Small folders

- `extension/`: What runs in the browser: the manifest and its background script.
- `tests/`: The host between a fake browser and a fake island, and the packed extension.

## Files

- `default.nix`: isla-tabs: the Isla Tabs browser extension, packed and signed, and the native messaging host that carries its words to the island.
- `host.py`: isla-tabs-host: the native messaging host Chrome runs for the Isla Tabs extension, a pipe between it and the island's socket.
- `pack.py`: Packs the Isla Tabs extension at build time: the folder to load by hand, and the signed .crx and update.xml Chrome's policy installs.

<!-- pages:end -->
