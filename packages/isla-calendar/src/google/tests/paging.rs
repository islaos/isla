//! Listing: paging, the sync token, and the 410 reset.

use super::{Counter, Script, api};
use crate::google::calls::{self, List};
use crate::model::Calendar;
use crate::sync::cache::AccountCache;
use crate::sync::series::sync_calendar;

#[test]
fn listing_follows_pages_and_keeps_the_sync_token() {
    let script = Script::new(vec![
        (200, r#"{"items": [{"id": "1"}], "nextPageToken": "p2"}"#),
        (200, r#"{"items": [{"id": "2"}], "nextSyncToken": "s1"}"#),
    ]);
    let listing = calls::events_list(
        &api(&script, Counter::new(3600)),
        "a",
        "me@x.example",
        &List::Window { from: 0, to: 1 },
    )
    .unwrap();
    assert_eq!(listing.items.len(), 2);
    assert_eq!(listing.next_sync.as_deref(), Some("s1"));
    let urls: Vec<String> = script.seen().into_iter().map(|r| r.url).collect();
    assert!(
        urls[0]
            .contains("/calendars/me%40x.example/events?singleEvents=true&maxResults=2500&showDeleted=false")
    );
    assert!(urls[0].contains("timeMin=1970-01-01T00%3A00%3A00Z"));
    assert!(urls[1].ends_with("pageToken=p2"));
}

#[test]
fn a_410_drops_the_sync_token_and_fetches_the_window() {
    let item = r#"{"id": "e1", "summary": "A", "start": {"dateTime": "2026-10-06T12:00:00Z"},
        "end": {"dateTime": "2026-10-06T13:00:00Z"}, "organizer": {"self": true}}"#;
    let script = Script::new(vec![
        (
            410,
            r#"{"error": {"code": 410, "message": "Sync token is no longer valid", "errors": [{"reason": "fullSyncRequired"}]}}"#,
        ),
        (200, &format!(r#"{{"items": [{item}], "nextSyncToken": "fresh"}}"#)),
    ]);
    let calendar = Calendar { id: "cal".into(), access_role: "owner".into(), ..Calendar::default() };
    let mut cache = AccountCache { from: 0, to: i64::MAX, ..AccountCache::default() };
    cache.sync_tokens.insert("cal".into(), "stale".into());
    sync_calendar(&api(&script, Counter::new(3600)), "a", &calendar, &mut cache).unwrap();
    let seen = script.seen();
    assert!(seen[0].url.contains("syncToken=stale"));
    assert!(seen[1].url.contains("timeMin=") && !seen[1].url.contains("syncToken"));
    assert_eq!(cache.sync_tokens["cal"], "fresh");
    assert_eq!(cache.events.len(), 1);
}
