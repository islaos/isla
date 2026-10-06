pragma ComponentBehavior: Bound
// The detail pane's hero: calendar chip (and Somente leitura), edit/delete/more, title, when line with the live pill, recurrence and invite lines, on the calendar colour's gradient.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.services.system
import qs.ui
import "../detail-text.js" as Copy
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

        Item {
            width: parent.width
            height: 28

            Row {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - acts.width - 6
                spacing: 6
                clip: true

                Chip {
                    size: 26
                    clickable: false
                    face: Theme.mix(Theme.sheet, Qt.color(hero.event.color || Theme.accent), 0.12)
                    glyph: hero.event.accountGlyph || ""
                    glyphColor: Theme.inkDim
                    dot: hero.event.color
                    text: Copy.calLabel(hero.event)
                }
                Chip {
                    visible: hero.readOnly
                    size: 26
                    clickable: false
                    outline: true
                    glyph: hero.ics ? G.rss : G.lock
                    text: hero.ics ? "Read only (ICS)" : "Read only"
                }
            }
            Row {
                id: acts

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                CircleButton {
                    visible: !hero.readOnly
                    diameter: 28
                    dim: true
                    glyph: G.pencil
                    glyphSize: 15
                    label: "Edit (E)"
                    onClicked: hero.view.edit()
                }
                CircleButton {
                    visible: !hero.readOnly
                    diameter: 28
                    dim: true
                    glyph: G.trash
                    glyphSize: 15
                    label: "Delete (Del)"
                    onClicked: hero.view.remove()
                }
                CircleButton {
                    id: moreButton

                    diameter: 28
                    dim: true
                    glyph: G.dots
                    glyphSize: 15
                    label: "More actions"
                    onClicked: hero.more(moreButton)
                }
                CircleButton {
                    visible: hero.view.mode !== "agenda" && !hero.view.searching
                    diameter: 28
                    dim: true
                    glyph: G.close
                    glyphSize: 15
                    label: "Close (Esc)"
                    onClicked: hero.view.closePane()
                }
            }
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
                height: 20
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

    component HeroLine: Item {
        id: line

        property string glyph
        property string text
        property bool accent: false

        width: lineRow.implicitWidth
        height: visible ? 23 : 0

        Row {
            id: lineRow

            y: 5
            height: 18
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: line.glyph
                size: 14
                color: line.accent ? Theme.accent : Theme.inkFaint
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: line.text
                font.family: Theme.font
                font.pointSize: Theme.pt(12.5)
                color: line.accent ? Theme.accent : Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
}
