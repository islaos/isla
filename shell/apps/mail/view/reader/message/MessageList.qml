pragma ComponentBehavior: Bound

// The conversation's messages, one MessageItem each, kept in place across reloads.
import QtQuick
import qs.services.state
import qs.services.system
import qs.apps.mail
import qs.apps.mail.view.kit

Column {
    id: list

    // The view's MailState.
    required property var mail
    // A ListModel of {tid}, the message ids in order.
    required property var rows
    // The messages by id.
    required property var byId
    // Message id: open.
    required property var expanded
    required property Flickable flick
    required property var profile

    signal toggled(string id)
    signal noticed(string text)

    // Copy the selection of whichever message holds one.
    function copySelection() {
        for (let i = 0; i < repeater.count; i++) {
            const it = repeater.itemAt(i) as MessageItem;
            if (it)
                it.copy();
        }
    }

    Repeater {
        id: repeater

        model: list.rows

        MessageItem {
            required property string tid

            width: list.width
            message: list.byId[tid] || ({
                    id: tid
                })
            now: Clock.now
            expanded: !!list.expanded[tid]
            imagesShown: list.mail.imagesFor === list.mail.openId
            flick: list.flick
            profile: list.profile
            onToggled: list.toggled(tid)
            onImagesWanted: {
                list.mail.imagesFor = list.mail.openId;
                MailStore.showImages();
            }
            onLinkOpened: url => list.mail.triage.openLink(url)
            onNoticed: text => list.noticed(text)
        }
    }
}
