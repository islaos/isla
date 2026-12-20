pragma Singleton

// Slack's console messages ("isla:...") from the injected script, applied to the app.
import QtQuick
import Quickshell
import qs.apps.slack
import qs.services.state

// What each one reports is listed on Slack.qml's onPageMessage.
Singleton {
    function handle(app, message) {
        if (message.startsWith("isla:huddle:")) {
            SlackCalls.report(message);
            return;
        }
        if (message.startsWith("isla:health:")) {
            console.warn(`Slack health: hooks missing ${message.slice(12)}`);
            return;
        }
        let m = /^isla:others:(\d+)$/.exec(message);
        if (m) {
            app.othersCount = Number(m[1]);
            IslaState.slackUnread = app.titleCount + app.othersCount;
            return;
        }
        if (message.startsWith("isla:teams:")) {
            app.teams = SlackPage.parseTeams(message.slice(11)) ?? app.teams;
            return;
        }
        m = /^isla:folded:([01])$/.exec(message);
        if (m) {
            IslaState.setSlackPref("slackFolded", m[1] === "1");
            return;
        }
        m = /^isla:pref:(pillCount|channelBanners):([01])$/.exec(message);
        if (m) {
            IslaState.setSlackPref(m[1] === "pillCount" ? "slackPillCount" : "slackChannelBanners", m[2] === "1");
            return;
        }
        if (message === "isla:quit")
            IslaState.quitWebApp("slack");
    }
}
