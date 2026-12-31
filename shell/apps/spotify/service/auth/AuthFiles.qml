// Spotify sign-in files: client config, settings and the token file, watched for changes.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    required property bool mock
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/isla" // i18n: not text
    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/isla/spotify.json" // i18n: not text
    readonly property string tokenPath: stateDir + "/spotify-token.json"
    readonly property string settingsPath: stateDir + "/spotify-settings.json"

    property alias config: configData
    property alias settings: settingsData
    property alias configFile: configF
    property alias settingsFile: settingsF
    property alias tokenFile: tokenF

    signal tokenLoaded
    signal tokenFailed

    JsonAdapter {
        id: configData

        property string client_id: ""
        property int redirect_port: 8974
        property string device_name: "Isla" // i18n: not text
    }

    JsonAdapter {
        id: settingsData

        property bool play_here: true
        property bool premium_required: false
    }

    FileView {
        id: configF

        path: root.mock ? "" : root.configPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: configData
    }

    FileView {
        id: settingsF

        path: root.mock ? "" : root.settingsPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: settingsData
    }

    FileView {
        id: tokenF

        path: root.mock ? "" : root.tokenPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.tokenLoaded()
        onLoadFailed: root.tokenFailed()
    }
}
