// The settings IslaState keeps across restarts, with their defaults (state.json's keys).

import Quickshell.Io

JsonAdapter {
    property bool reserve: false
    property bool dnd: false
    property bool minimal: false
    property bool whatsappFolded: false
    property bool whatsappRunning: false
    property bool slackRunning: false
    property bool slackFolded: false
    property bool slackPillCount: true
    property bool slackChannelBanners: true
    property real slackZoom: 1.4
    property real whatsappZoom: 1
    property string filesView: "list"
    property string filesSort: "name"
    property bool filesSortDesc: false
    property bool filesHidden: false
}
