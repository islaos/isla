// Every state the island can show, as the Activity children of its body.
import QtQuick
import qs.pill
import qs.annotate
import qs.apps.calendar
import qs.apps.discord
import qs.apps.files
import qs.apps.mail
import qs.apps.slack
import qs.apps.settings
import qs.apps.spotify
import qs.apps.telegram
import qs.apps.viewer
import qs.apps.whatsapp
import qs.apps.ytmusic
import qs.control
import qs.launcher
import qs.notifications
import qs.notifications.screen
import qs.osd
import qs.pairing
import qs.panel
import qs.pill.edit
import qs.pill.glances
import qs.session
import qs.share

// The states, by priority. The window passes its screen, deck and picker tray;
// it reads back the views whose size it needs (files, the web apps).
ActivityStage {
    id: views

    required property var deck
    required property string screenName
    required property var output
    required property bool launcherHere
    required property var picker

    readonly property alias pager: pager
    readonly property alias expanded: expanded
    readonly property alias banner: banner
    readonly property alias cardView: cardView
    readonly property alias annotate: annotate
    readonly property alias files: files
    readonly property var webViews: [whatsapp, slack, discord, telegram]

    // The states, by priority: the glance pager 0 (always
    // wanted), volume, microphone and brightness OSDs 40, the
    // panel, glance cards and the screens (notifications,
    // settings, Control center) 50, notification banner 90, Spotify, the web apps,
    // Files, Calendar, Mail, Settings and Isla Viewer 95 (never open together), launcher and
    // screen share picker 100 (the picker closes the launcher),
    // the Annotate toolbar 104, the session countdown 105 and
    // the Bluetooth pairing card 110 (over anything open).

    GlancePager {
        id: pager

        deck: views.deck
        screenName: views.screenName
    }

    VolumeOsdView {
        screenName: views.screenName
    }
    MicOsdView {
        screenName: views.screenName
    }
    LayoutOsdView {
        screenName: views.screenName
    }
    BrightnessOsdView {
        screenName: views.screenName
    }
    DemoOsdView {
        screenName: views.screenName
    }

    ExpandedView {
        id: expanded

        screenName: views.screenName
        deck: views.deck
    }

    GlanceCardView {
        id: cardView

        deck: views.deck
        screenName: views.screenName
    }

    // Edit mode's chips row (48) while the deck edits.
    GlanceEditor {
        deck: views.deck
    }

    NotificationsView {
        deck: views.deck
        screenName: views.screenName
    }

    ControlView {
        deck: views.deck
        screenName: views.screenName
    }

    NotificationView {
        id: banner

        deck: views.deck
        screenName: views.screenName
    }

    SpotifyActivity {
        screenName: views.screenName
    }

    // WhatsApp Web, opened from IPC (toggleWhatsApp). Keyboard
    // activity like Spotify; the page stays loaded while hidden.
    WhatsAppView {
        id: whatsapp

        output: views.output
        picker: views.picker
    }

    // Slack's web client, opened from IPC (toggleSlack, Super+A).
    // Keyboard activity like WhatsApp; the page stays loaded while
    // hidden.
    SlackView {
        id: slack

        output: views.output
        picker: views.picker
    }

    // Discord's web app, opened from IPC (toggleDiscord, Super+G).
    DiscordView {
        id: discord

        output: views.output
        picker: views.picker
    }

    // Telegram Web A, opened from IPC (toggleTelegram, Super+T).
    TelegramView {
        id: telegram

        output: views.output
        picker: views.picker
    }

    // YouTube Music, opened from IPC (isla-ytmusic toggle, Super+Y).
    YouTubeMusicView {
        output: views.output
    }

    // Isla Files, opened from IPC (toggleFiles, Super+E).
    FilesView {
        id: files

        output: views.output
    }

    // Isla's calendar, opened from IPC (openCalendar, Super+Shift+C)
    // and the Calendar glance.
    CalendarView {
        output: views.output
    }

    // Mail, opened from IPC (toggleMail, Super+Shift+M), Home's
    // Mail button and a mail banner's Open.
    MailView {
        output: views.output
    }

    // The Settings app (SettingsApp: the launcher,
    // Super+Shift+comma, isla-settings, More settings).
    SettingsAppView {
        output: views.output
        deck: views.deck
    }

    // Isla Viewer (Viewer: the screenshot notification's Open,
    // isla-viewer, isla-open viewer for pictures and videos).
    ViewerView {
        output: views.output
    }

    LauncherView {
        wanted: views.launcherHere
    }

    // The screen share picker, asked through IPC (pickShare) by
    // isla-share-picker when an app starts a screen share.
    SharePickerView {
        screenName: views.screenName
    }

    // The countdown before Log out, Restart and Shut down
    // (services/power/Session) on the monitor it was asked on.
    SessionView {}

    // Annotate's toolbar (Super+Shift+D, isla-annotate) and,
    // while it runs, its drawing layer over this monitor.
    AnnotateView {
        id: annotate

        screenName: views.screenName
    }

    // The Bluetooth pairing card, asked by isla-system's agent
    // (services/bluetooth/Pairing) on the monitor that had the
    // focus; whatever it covers comes back after the answer.
    PairingView {
        screenName: views.screenName
    }
}
