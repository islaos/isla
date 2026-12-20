//! Tests of the op to Gmail change mapping.

use super::*;

#[test]
fn ops_map_to_gmail_changes() {
    let store = |op: &str| change(op, "Fam&AO0-lia").unwrap();
    assert_eq!(store("archive"), Change::Store("-X-GM-LABELS.SILENT (\\Inbox)".into()));
    assert_eq!(store("read"), Change::Store("+FLAGS.SILENT (\\Seen)".into()));
    assert_eq!(store("label"), Change::Store("+X-GM-LABELS.SILENT (\"Fam&AO0-lia\")".into()));
    // Undoing trash goes back to All Mail, not straight to the Inbox.
    assert_eq!(store("untrash"), Change::Out("trash"));
    assert_eq!(store("spam"), Change::Into("spam"));
    assert!(change("label", "").is_err() && change("explode", "").is_err());
}
