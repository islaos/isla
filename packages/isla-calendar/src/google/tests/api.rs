//! The client's behaviour: token cache, 401 handling, error codes, rate
//! limit retries (paging and the 410 reset are in `paging`).

use std::sync::atomic::Ordering;
use std::time::{Duration, Instant};

use super::{Counter, Script, api};
use crate::google::errors::classify;
use crate::google::tokens::Tokens;
use crate::sync::cache::AccountCache;

#[test]
fn tokens_are_reused_until_60s_before_expiry() {
    let source = Counter::new(3600);
    let tokens = Tokens::new(Box::new(source.clone()));
    let now = Instant::now();
    assert_eq!(tokens.get_at("a", now).unwrap(), "token-1");
    assert_eq!(tokens.get_at("a", now + Duration::from_secs(3539)).unwrap(), "token-1");
    assert_eq!(tokens.get_at("a", now + Duration::from_secs(3541)).unwrap(), "token-2");
    assert_eq!(tokens.get_at("b", now).unwrap(), "token-3", "one token per account");
    assert_eq!(source.issued.load(Ordering::SeqCst), 3);
}

#[test]
fn a_401_ensures_credentials_and_retries_once() {
    let script = Script::new(vec![(401, ""), (200, r#"{"ok": true}"#)]);
    let source = Counter::new(3600);
    let result = api(&script, source.clone()).call("a", "GET", "/users/me/calendarList", None).unwrap();
    assert_eq!(result["ok"], true);
    assert_eq!(source.ensured.load(Ordering::SeqCst), 1);
    let seen = script.seen();
    assert_eq!(seen[0].headers[0].1, "Bearer token-1");
    assert_eq!(seen[1].headers[0].1, "Bearer token-2", "the retry carries a fresh token");
}

#[test]
fn a_second_401_is_reauth() {
    let script = Script::new(vec![(401, ""), (401, "")]);
    let failure = api(&script, Counter::new(3600)).call("a", "GET", "/x", None).unwrap_err();
    assert_eq!(failure.code, "reauth");
    assert_eq!(script.seen().len(), 2, "one retry only");
}

#[test]
fn failed_ensure_credentials_is_reauth() {
    let script = Script::new(vec![(401, "")]);
    let source = Counter { ensure_fails: true, ..Counter::new(3600) };
    let failure = api(&script, source).call("a", "GET", "/x", None).unwrap_err();
    assert_eq!(failure.code, "reauth");
}

fn google_error(status: u16, reason: &str) -> String {
    format!(
        r#"{{"error": {{"code": {status}, "message": "msg", "errors": [{{"domain": "global", "reason": "{reason}"}}]}}}}"#
    )
}

#[test]
fn forbidden_reasons() {
    assert_eq!(classify(403, &google_error(403, "accessNotConfigured")).code, "apiDisabled");
    let blocked = classify(403, &google_error(403, "admin_policy_enforced"));
    assert_eq!(blocked.code, "blocked");
    assert!(blocked.message.starts_with("admin_policy_enforced"), "the reason leads the message");
    assert_eq!(classify(403, &google_error(403, "forbidden")).code, "readOnly");
    assert_eq!(classify(403, &google_error(403, "rateLimitExceeded")).code, "rateLimit");
    assert_eq!(classify(400, r#"{"error": "admin_policy_enforced"}"#).code, "invalid");
    let details = r#"{"error": {"code": 403, "message": "m", "status": "PERMISSION_DENIED",
        "details": [{"@type": "type.googleapis.com/google.rpc.ErrorInfo", "reason": "SERVICE_DISABLED"}]}}"#;
    assert_eq!(classify(403, details).code, "apiDisabled");
    assert_eq!(classify(404, "").code, "notFound");
    assert_eq!(classify(412, "").code, "conflict");
    assert_eq!(classify(500, "oops").code, "http");
}

#[test]
fn a_refused_calendar_list_blocks_the_account() {
    let script = Script::new(vec![(403, &google_error(403, "forbidden"))]);
    let mut cache = AccountCache::default();
    let failure =
        crate::sync::account::fetch(&api(&script, Counter::new(3600)), "a", &mut cache).unwrap_err();
    assert_eq!(failure.code, "blocked");
}

#[test]
fn rate_limits_back_off_then_succeed() {
    let limited = google_error(403, "userRateLimitExceeded");
    let script = Script::new(vec![(429, ""), (403, &limited), (200, "{}")]);
    assert!(api(&script, Counter::new(3600)).call("a", "GET", "/x", None).is_ok());
    assert_eq!(script.seen().len(), 3);
}

#[test]
fn no_answer_is_offline() {
    let script = Script::new(vec![]);
    assert_eq!(api(&script, Counter::new(3600)).call("a", "GET", "/x", None).unwrap_err().code, "offline");
}

#[test]
fn move_posts_to_the_move_endpoint_with_the_destination() {
    let script = Script::new(vec![(200, r#"{"id": "e1"}"#)]);
    let moved = crate::google::calls::move_event(
        &api(&script, Counter::new(3600)),
        "a",
        "primary",
        "e1",
        "work@group",
    )
    .unwrap();
    assert_eq!(moved["id"], "e1");
    let seen = script.seen();
    assert_eq!(seen[0].method, "POST");
    assert!(seen[0].url.contains("/calendars/primary/events/e1/move?"), "{}", seen[0].url);
    assert!(seen[0].url.contains("destination=work%40group"), "{}", seen[0].url);
}
