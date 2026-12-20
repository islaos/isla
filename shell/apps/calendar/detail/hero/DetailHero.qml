pragma ComponentBehavior: Bound
// The detail pane's hero: calendar chip (and Read only), edit/delete/more, title, when line with the live pill, recurrence and invite lines, on the calendar colour's gradient.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.services.system
import qs.ui
import "../lib/detail-text.js" as Copy
import "../../compose/glyphs.js" as G

Rectangle {
    id: hero

    required property var view
    required property var event
    readonly property var account: CalendarStore.revision >= 0 ? CalendarStore.account(event.accountId) : null
    readonly property bool ics: account !== null && account.state === "ics"
    readonly property bool readOnly: event.readOnly || ics
    readonly property var live: Copy.status(event, Clock.now.getTime())

    signal more(Item anchor)

    implicitHeight: column.implicitHeight + 21
    radius: 20
    border.width: event.invite ? 1 : 0
    border.color: Qt.alpha(Theme.accent, 0.42)
    // The calendar colour over the view's surface, so it reads in Light and Dark.
    gradient: Gradient {
        GradientStop {
            position: 0
            color: Theme.mix(Theme.sheet, Qt.color(hero.event.color || Theme.accent), 0.3)
        }
        GradientStop {
            position: 0.62
            color: Theme.mix(Theme.sheet, Qt.color(hero.event.color || Theme.accent), 0.09)
        }
        GradientStop {
            position: 1
            color: Theme.raised
        }
    }

    Column {
        id: column

        x: 14
        y: 9
        width: parent.width - 22

        HeroActions {
            width: parent.width
            view: hero.view
            event: hero.event
            readOnly: hero.readOnly
            ics: hero.ics
            onMore: anchor => hero.more(anchor)
        }
        Text {
            topPadding: 8
            bottomPadding: 4
            width: parent.width - 6
            text: hero.event.title
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(19)
            font.weight: Font.Bold
            lineHeight: 24
            lineHeightMode: Text.FixedHeight
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Flow {
            width: parent.width
            spacing: 8

            Text {
                width: Math.min(implicitWidth, parent.width)
                height: 20
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                text: Copy.when(hero.event, Clock.now)
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.features: {
                    "tnum": 1
                }
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            StatusPill {
                text: hero.live.text
                kind: hero.live.kind
            }
        }
        HeroLine {
            visible: hero.event.recurrenceText !== ""
            glyph: G.repeat
            text: hero.event.recurrenceText
        }
        HeroLine {
            visible: hero.event.invite
            glyph: G.email
            text: "Invite from " + Copy.host(hero.event) + ", no reply yet"
            accent: true
        }
    }
}
