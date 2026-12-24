# Notifications

The notification service, its banners and history.

`NotificationCenter` is the session's notification daemon, so it lives here and not in `services/`. `notice/` decides how a new one shows on the focused island: a temporary glance, an ear beside a busy island, or Pending. The banner, the panel's history and the notifications screen all read from it.

- Pending, shared by the monitors: [`services/island`](../services/island/Pending.qml)
- Reference: [`storybook/src/notifications`](../../storybook/src/notifications/README.md)

<!-- pages:start -->

## Small folders

- `banner/`: What the banner shows: text, actions and the reply input.
- `history/`: The panel history's header and rows.
- `notice/`: What happens to a new notification: its picture, where it shows, muting and replies.
- `screen/`: The notifications screen: Pending and earlier ones, mark all read and clear.
- `undo/`: Clear all with Undo, and the confirm toast.

## Files

- `AppMark.qml`: The app on a sender picture: its icon small on the corner, cut out by a ring of the surface under it.
- `BannerButton.qml`: One of a banner's pill buttons: a notification's action, or Reply, as bold text (and a glyph) on the fill.
- `NotificationCenter.qml`: Notification daemon service: history, Do Not Disturb, and routing new ones to the island's temporary glances, ears and Pending.
- `NotificationHistory.qml`: The latest notifications on the panel, with the notifications screen, Do not disturb and Clear.
- `NotificationView.qml`: Notification banner view: the island opens into one notification with its actions and the reply field.
- `NotificationsIpc.qml`: The `isla-notifications` IPC target: clear the notifications on screen (Super+Shift+N) and open the newest one.
- `ReplyField.qml`: A reply composer for one notification: Enter sends, Shift+Enter breaks the line, Esc cancels; shows sending, sent and failed.

<!-- pages:end -->
