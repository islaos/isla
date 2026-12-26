// The apps a user can turn off (modules.isla.apps in Nix, the Settings app's Apps), and the keys Features shows: the one place that answers "is this app on".

import QtQuick
import qs.services.state
import "../../guide/features.js" as Registry

// The link of IslaState's chain between IslaStateSettings and
// IslaStateViews. An app Nix turned off stays off whatever was saved;
// otherwise the user's saved choice stands (Spotify's is the older
// spotifyEnabled, the rest are listed in appsOff).
IslaStateSettings {
    id: root

    readonly property var appNames: ["slack", "whatsapp", "discord", "telegram", "spotify", "ytmusic", "files", "calendar", "mail"]
    // Not installed: Nix turned it off.
    readonly property var appsOffByNix: NixConfig.appsOff
    // {name: bool}, Nix's choice over the user's.
    readonly property var appsEnabled: {
        const on = {};
        for (const name of appNames)
            on[name] = !appsOffByNix.includes(name) && (name === "spotify" ? saved.spotifyEnabled : !saved.appsOff.includes(name));
        return on;
    }
    // The apps that are their maker's site, which Isla restyles.
    readonly property var siteApps: ["slack", "whatsapp", "discord", "telegram", "ytmusic"]
    readonly property var appsOriginalByNix: NixConfig.appsOriginal
    // {name: bool}, false: the site's own look. Nix's choice over the
    // user's; Slack's saved one is the older slackRestyle.
    readonly property var appsRestyle: {
        const on = {};
        for (const name of siteApps)
            on[name] = !appsOriginalByNix.includes(name) && (name === "slack" ? saved.slackRestyle : !saved.appsOriginal.includes(name));
        return on;
    }
    // Isla's Spotify app: off, it is inert and hidden, and Media reads
    // MPRIS alone.
    readonly property bool spotifyEnabled: appsEnabled.spotify
    // What Features leaves out and the keys it shows (features.js).
    readonly property var featureView: ({
            off: appNames.filter(n => !appsEnabled[n]),
            keys: NixConfig.keys
        })

    // Whether Nix sets this state.json key (modules.isla.settings); the
    // rows showing it say so (SettingRow, SwitchRow `nixKey`).
    function nixSets(key) {
        return key in NixConfig.settings;
    }

    // The user's switch for an app (Settings, Apps); quits it when off.
    function setAppOn(name, on) {
        if (name === "spotify")
            setIslandPref("spotifyEnabled", on);
        else
            setIslandPref("appsOff", saved.appsOff.filter(n => n !== name).concat(on ? [] : [name]));
    }

    // The user's choice of a site's look (Settings, Apps).
    function setAppRestyle(name, on) {
        if (name === "slack")
            setIslandPref("slackRestyle", on);
        else
            setIslandPref("appsOriginal", saved.appsOriginal.filter(n => n !== name).concat(on ? [] : [name]));
    }

    // "Super+Shift+S", the keys of a Features entry as configured; "" for
    // none. `chord` prefers a bind with modifiers over a lone key (Print).
    function keyText(id, chord) {
        const entry = Registry.byId(id, featureView);
        if (!entry)
            return "";
        const first = chord ? entry.keys.find(k => !k.startsWith(",")) : undefined;
        return Registry.keyText(first ? Object.assign({}, entry, {
            keys: [first]
        }) : entry);
    }

    // `label` with its keys in parentheses, when it has any.
    function withKey(label, id, chord) {
        const keys = keyText(id, chord);
        return keys ? label + " (" + keys + ")" : label; // i18n: not text
    }

    // The calendar's choices (IslaSettings' calendar keys, without the
    // prefix), for CalendarStore; changed through setIslandPref.
    readonly property var calendarPrefs: ({
            accounts: saved.calendarAccounts,
            setUp: saved.calendarSetUp,
            defaultId: saved.calendarDefault,
            hidden: saved.calendarHidden,
            shown: saved.calendarShown,
            colors: saved.calendarColors,
            labels: saved.calendarLabels
        })
}
