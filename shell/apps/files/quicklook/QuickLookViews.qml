pragma ComponentBehavior: Bound

// Quick Look's per-kind body components: glyph card, spinner, image, PDF, text and media.
import QtQuick
import qs.apps.files.quicklook.body
import qs.apps.files.picker

QtObject {
    id: views

    // The Quick Look overlay and its controller.
    required property var host
    required property var controller

    readonly property Component cardView: Component {
        GlyphCard {
            file: views.controller.current
            meta: views.controller.meta(views.controller.current)
            note: views.controller.cardNote()
        }
    }

    readonly property Component loadingView: Component {
        Item {
            PickSpinner {
                anchors.centerIn: parent
                size: 22
            }
        }
    }

    readonly property Component imageView: Component {
        ImageBody {
            file: views.controller.current
            meta: views.controller.meta(views.controller.current)
            source: views.controller.mediaPath
            playing: views.host.active
        }
    }

    readonly property Component pdfView: Component {
        PdfBody {
            file: views.controller.current
            meta: views.controller.meta(views.controller.current)
            source: views.controller.source
            onDetailLearned: detail => views.controller.detail = detail
        }
    }

    readonly property Component textView: Component {
        TextBody {
            file: views.controller.current
            meta: views.controller.meta(views.controller.current)
            answer: views.controller.text
        }
    }

    readonly property Component mediaView: Component {
        MediaBody {
            file: views.controller.current
            meta: views.controller.meta(views.controller.current)
            source: views.controller.mediaPath
            onDurationLearned: ms => views.controller.showDuration(ms)
        }
    }
}
