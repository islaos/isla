pragma ComponentBehavior: Bound

// The app's overlays, innermost last: the quick add layer, popovers, sheets over a dim layer, the toast.
import QtQuick
import qs.apps.calendar.view.overlay

// Fills the view, so positions in it are positions in the view.
Item {
    id: overlays

    required property var view
    readonly property Item popoverItem: popovers.item

    signal accountsNavigate(string target, string accountId)

    function toast(text, actionLabel, action) {
        toastBox.show(text, actionLabel, action);
    }

    QuickLayer {
        view: overlays.view
    }
    PopoverHost {
        id: popovers

        anchors.fill: parent
        view: overlays.view
        onAccountsNavigate: (target, accountId) => overlays.accountsNavigate(target, accountId)
    }
    SheetHost {
        anchors.fill: parent
        view: overlays.view
    }
    AppToast {
        id: toastBox

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 54
    }
}
