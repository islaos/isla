// Dev IPC for Spotify in mock mode (`spotifydev`), one per SpotifyView host; IslaWindow loads it only while Spotify.mock.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.spotify
import qs.services.state
import "dev-control.js" as Control

// IslaWindow: Loader.setSource(".../SpotifyDevHook.qml", { view, hostName })
// only while Spotify.mock: that monitor opens and closes through IslaState,
// as Super+S and the `isla` IPC do. The dev harness loads it the same way
// with `controls` { open(), close(), isOpen() } of its own. Every host
// registers in dev-control.js; the first one serves the IPC.
// ISLA_SPOTIFY_MOCK_LIBRARY=large gives the mock its large library (mock/large.js).
//
// `qs ipc call spotifydev <fn> <args>` (in the sandbox: `isla-sandbox qs ipc
// call ...`). Functions an area has not landed yet do nothing and return
// "missing" where they return text.
//
//   set '<json>'            merge mock store fields (mock/player-state.js), returns the mock store
//   scenario <name>         a named situation from a fresh store; reset: every scene's start
//   auth <state>            unconfigured | signedOut | authorizing | ready
//   latency <ms>, reduced <bool>, lyricStrip <bool>, lyrics <ok|offline|hang>
//   poll <bool>             holds Spotify's polling while Spotify is closed, as a
//                           playing spotifyd's MPRIS would keep the island fresh
//   open, openOn <screen>, close, present <player|browse|lyrics|keys>, devices <bool>
//   browse <section>, search <text>, page <kind> <arg> (show: "podcast"), select <index>,
//   scroll <y>              springs the browser list to y
//   key <name>              a synthetic key to the view: Down, Return, ctrl+y, shift+Tab, alt+Up, "?"
//   notice <text> <kind>    info | ok | error
//   next, previous, playPause   the client's transport (the media keys' path)
//   state                   the client's state and the mock store as JSON
Item {
    id: hook

    property Item view: null
    // The host's name: a monitor (DP-2, DP-4) or "harness".
    property string hostName: ""
    // { open(), close(), isOpen() }; null: the monitor `hostName` through IslaState.
    property var controls: null
    property bool serving: false

    function monitorControls(name) {
        return {
            open: () => IslaState.openSpotify(name),
            close: () => IslaState.closeSpotify(),
            isOpen: () => IslaState.spotifyScreen === name
        };
    }

    visible: false
    Component.onCompleted: {
        Control.setLibrary(Quickshell.env("ISLA_SPOTIFY_MOCK_LIBRARY") || "");
        serving = Control.register(hostName, Object.assign({ view: view }, controls || monitorControls(hostName)));
    }
    Component.onDestruction: Control.unregister(hostName)

    IpcHandler {
        enabled: hook.serving
        target: "spotifydev"

        function set(json: string): string {
            Control.apply(Spotify, JSON.parse(json));
            return JSON.stringify(Control.mockState());
        }

        function scenario(name: string): void {
            Spotify.setMockScenario(name, name === "connecting");
        }

        function reset(): void {
            Control.reset(Spotify, Theme);
        }

        function auth(name: string): void {
            Control.apply(Spotify, { auth: name });
        }

        function latency(ms: int): void {
            Spotify.mockLatency = ms;
        }

        function poll(on: bool): void {
            if (on)
                Spotify.hold(hook);
            else
                Spotify.release(hook);
        }

        function reduced(on: bool): void {
            Theme.reducedMotion = on;
        }

        function lyricStrip(on: bool): string {
            return Control.answer(Control.call(Spotify, "setLyricStrip", [on]));
        }

        function lyrics(mode: string): string {
            return Control.answer(Control.call(Spotify, "setMockLyrics", [mode]));
        }

        function open(): void {
            const h = Control.preferredHost();
            if (h)
                h.open();
        }

        function openOn(screen: string): void {
            Control.setPreferred(screen);
            open();
        }

        function close(): void {
            const h = Control.host();
            if (h)
                h.close();
        }

        // The final presentations through SpotifyView.present; on the base,
        // player and browse map to collapse() and showSection().
        function present(name: string): string {
            const v = Control.view();
            if (Control.call(v, "present", [name]))
                return "ok";
            if (name === "player" && v)
                v.collapse();
            else if (name === "browse" && v)
                v.showSection("playlists");
            else
                return "missing";
            return "ok";
        }

        function devices(on: bool): string {
            return Control.answer(Control.call(Control.view(), "openDevices", [on]));
        }

        function browse(section: string): void {
            Control.view().showSection(section);
        }

        function search(text: string): void {
            Control.view().openSearch(text);
        }

        // `qs ipc` takes "show" as its own subcommand: spell the show page "podcast".
        function page(kind: string, arg: string): string {
            const name = kind === "podcast" ? "show" : kind;
            return Control.answer(Control.call(Control.view().browserView, "openPage", [name, arg]));
        }

        function select(index: int): void {
            const b = Control.view().browserView;
            b.move(index - b.selected);
        }

        function scroll(y: int): string {
            const b = Control.view().browserView;
            return Control.answer(Control.call(b ? b.list : null, "scrollTo", [y, false]));
        }

        function notice(text: string, kind: string): void {
            Spotify.say(text, kind === "error");
        }

        // The client's own transport, as media keys drive it.
        function next(): void {
            Spotify.next();
        }

        function previous(): void {
            Spotify.previous();
        }

        function playPause(): void {
            Spotify.togglePlay();
        }

        // Feeds the view's key handler a synthetic key, as if typed. Prefix with
        // "shift+", "ctrl+" or "alt+"; a single character types it.
        function key(name: string): string {
            const mods = { shift: Qt.ShiftModifier, ctrl: Qt.ControlModifier, alt: Qt.AltModifier, meta: Qt.MetaModifier };
            const parts = name.length > 1 ? name.split("+") : [name];
            const rest = parts.pop() || "+";
            let modifiers = 0;
            parts.forEach(m => modifiers |= mods[m.toLowerCase()] || 0);
            const single = rest.length === 1;
            const code = single ? rest.toUpperCase().charCodeAt(0) : Qt["Key_" + rest];
            const text = single ? rest : rest === "Space" ? " " : "";
            const event = { key: code, modifiers: modifiers, text: text, accepted: false, isAutoRepeat: false };
            const v = Control.view();
            const inField = v.browserView.inField;
            const handled = v.handleKey(event, inField);
            // What a focused TextInput would do with keys the view passes on.
            if (!handled && inField && single && modifiers === 0)
                v.browserView.focusField(v.browserView.query + rest);
            return handled ? "handled" : "passed";
        }

        function state(): string {
            return JSON.stringify(Control.state(Spotify, Theme));
        }

        // Records the island body (the first clipping ancestor), the flying
        // cover and the lyrics scroll every frame for `ms`; `traced` returns
        // [t, w, h, coverX, coverY, coverSize, lyricsY].
        function trace(ms: int): void {
            tracer.samples = [];
            tracer.until = ms;
            tracer.t = 0;
            tracer.running = true;
        }

        function traced(): string {
            return JSON.stringify(tracer.samples);
        }
    }

    FrameAnimation {
        id: tracer

        property var samples: []
        property real until: 0
        property real t: 0

        function find(item, name) {
            if (!item)
                return null;
            if (item.objectName === name)
                return item;
            for (let i = 0; i < item.children.length; i++) {
                const hit = find(item.children[i], name);
                if (hit)
                    return hit;
            }
            return null;
        }

        onTriggered: {
            t += frameTime * 1000;
            let body = hook.view;
            while (body && !body.clip)
                body = body.parent;
            const art = find(hook.view, "flyingCoverArt");
            const lyr = find(hook.view, "lyricsContent");
            const scale = art && art.transform.length ? art.transform[0].xScale : 1;
            samples.push([Math.round(t), body ? Math.round(body.width) : 0, body ? Math.round(body.height) : 0, art ? Math.round(art.x) : null, art ? Math.round(art.y) : null, art ? Math.round(72 * scale) : null, lyr ? Math.round(lyr.y) : null]);
            if (t >= until)
                running = false;
        }
    }
}
