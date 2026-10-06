// Spotify's full player: titles and device chip, the lyric strip, the position and the transport (the cover belongs to the view).
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.lyrics
import qs.apps.spotify.player.header
import qs.services.state
import qs.ui

// The player presentation, 580 wide. Header text at (108, 16) next to the
// view's flying cover (72 at 20, 18); the lyric strip 556 x 32 at (12, 104)
// when it has a line to show; the position row at (20, 104 + strip) and the
// transport 552 x 52 at (14, 130 + strip). Height 200, 238 with the strip,
// 212 with nothing playing (the ResumeRow replaces position and transport).
// A Free account shows the PremiumCard in the strip and position row's
// place (238) with the transport and volume at 35%; offline dims the
// position and transport to 40% (the header shows why, the strip lives on).
Item {
    id: card

    property bool shown: false
    property bool showKeys: false
    property bool drawerOpen: false

    readonly property bool connecting: !Spotify.stateKnown
    readonly property bool idle: Spotify.track === null && Spotify.stateKnown
    // Offline keeps the last known state dimmed; a Free account can't play here.
    readonly property bool offline: !Spotify.online && !connecting
    readonly property bool premiumBlocked: !Spotify.premium && !idle && !connecting
    readonly property bool live: !connecting && !offline
    readonly property real restingOpacity: live ? 1 : 0.4
    readonly property bool hasStrip: !idle && !connecting && !premiumBlocked && strip.available
    readonly property int stripShift: hasStrip || premiumBlocked ? 38 : 0
    readonly property alias header: header
    readonly property alias strip: strip
    readonly property alias position: position
    readonly property alias shortcuts: shortcuts
    readonly property alias transport: transport
    readonly property alias volume: volume

    signal browse(string section)
    signal openLyrics
    signal openDevices
    signal openArtist

    implicitWidth: 580
    implicitHeight: idle ? 212 : 200 + stripShift

    // The keyboard focus walk (after the cover), visible controls only.
    function focusables() {
        const all = [header.like, header.chip.chip, strip, position.scrubber, shortcuts.search, shortcuts.queue, shortcuts.lyrics, transport.shuffle, transport.previous, transport.play, transport.next, transport.repeat, volume.mute, volume.bar];
        return all.filter(item => {
            for (let p = item; p && p !== card; p = p.parent)
                if (!p.visible || !p.enabled || p.opacity === 0)
                    return false;
            return true;
        });
    }

    // Rows below the strip move with it, 300 ms OutCubic (instant under reduced motion).
    component Shifted: Reveal {
        Behavior on y {
            enabled: !Theme.reducedMotion
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }
    }

    Reveal {
        shown: card.shown
        delay: 60
        fromScale: 0.96
        x: 108
        y: 16
        width: 452
        height: 76
        transformOrigin: Item.Left

        TrackHeader {
            id: header

            anchors.fill: parent
            drawerOpen: card.drawerOpen
            showKeys: card.showKeys
            onOpenDevices: card.openDevices()
            onOpenArtist: card.openArtist()
        }
    }

    Reveal {
        shown: card.shown && card.hasStrip
        delay: 90
        fromScale: 0.98
        x: 12
        y: 104
        width: 556
        height: 32

        LyricStrip {
            id: strip

            anchors.fill: parent
            previewMs: position.previewMs
            onOpenLyrics: card.openLyrics()
        }
    }

    // Free account: the card takes the strip and position row's place (height stays 238).
    Reveal {
        shown: card.shown && card.premiumBlocked
        delay: 90
        fromScale: 0.98
        x: 20
        y: 102
        width: 540
        height: 58

        PremiumCard {
            anchors.fill: parent
        }
    }

    Shifted {
        shown: card.shown && !card.idle && !card.premiumBlocked
        delay: 110
        fromScale: 0.98
        x: 20
        y: 104 + card.stripShift
        width: 540
        height: 20
        opacity: progress * card.restingOpacity
        enabled: shown && card.live

        PositionRow {
            id: position

            anchors.fill: parent
            track: Spotify.track
            showKeys: card.showKeys
        }
    }

    Shifted {
        shown: card.shown && !card.idle
        delay: 140
        fromScale: 0.97
        x: 14
        y: 130 + card.stripShift
        width: 552
        height: 52
        opacity: progress * card.restingOpacity
        enabled: shown && card.live

        PlayerShortcuts {
            id: shortcuts

            anchors.verticalCenter: parent.verticalCenter
            showKeys: card.showKeys
            onBrowse: section => card.browse(section)
            onOpenLyrics: card.openLyrics()
        }

        TransportControls {
            id: transport

            anchors.centerIn: parent
            showKeys: card.showKeys
            opacity: card.premiumBlocked ? 0.35 : 1
            enabled: !card.premiumBlocked

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }
        }

        VolumeControl {
            id: volume

            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            showKeys: card.showKeys
            opacity: card.premiumBlocked ? 0.35 : 1
            enabled: !card.premiumBlocked
        }
    }

    Reveal {
        shown: card.shown && card.idle
        delay: 110
        fromScale: 0.98
        x: 20
        y: 104
        width: 540
        height: 102

        ResumeRow {
            anchors.fill: parent
            shown: card.shown && card.idle
        }
    }
}
