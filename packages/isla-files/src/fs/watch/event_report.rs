// The reports the loop sends once changes settle.

use super::*;

/// Sends `dirChanged` for every label whose changes settled by `now`.
pub(super) fn report_dirs(watcher: &Watcher, pending: &mut Pending, now: Instant) {
    let due: Vec<String> = pending
        .iter()
        .filter(|(_, (first, last))| now >= *last + DEBOUNCE || now >= *first + MAX_DELAY)
        .map(|(label, _)| label.clone())
        .collect();
    for label in due {
        pending.remove(&label);
        crate::proto::event("dirChanged", json!({ "path": label }));
        if label == TRASH {
            // The trash place shows whether it holds anything.
            watcher.mark_places();
        }
    }
}

/// Sends `placesChanged` once the places settled by `now`.
pub(super) fn report_places(watcher: &Watcher, now: Instant) {
    let due = {
        let mut state = lock(&watcher.state);
        match state.places_dirty {
            Some(at) if now >= at + PLACES_DEBOUNCE => {
                state.places_dirty = None;
                true
            }
            _ => false,
        }
    };
    if due {
        refresh_trash();
        refresh_bookmarks();
        crate::proto::event("placesChanged", json!({}));
    }
}

/// Sends `driveBackupsChanged` once Drive's backups were quiet for
/// `DRIVE_DEBOUNCE`.
pub(super) fn report_drive(watcher: &Watcher, now: Instant) {
    let due = {
        let mut state = lock(&watcher.state);
        match state.drive_dirty {
            Some(at) if now >= at + DRIVE_DEBOUNCE => {
                state.drive_dirty = None;
                true
            }
            _ => false,
        }
    };
    if due {
        refresh_drive();
        crate::drive::backups_changed();
    }
}
