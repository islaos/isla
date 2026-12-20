//! Tests of rule composition and the notify verdicts.

use super::*;
use serde_json::json;

fn rule(category: &str, from: &str, query: &str) -> Rule {
    Rule { category: category.into(), from: from.into(), query: query.into() }
}

#[test]
fn a_rule_is_the_and_of_its_parts() {
    assert_eq!(rule("primary", "ana@x.example", "").gmail(), "category:personal from:(ana@x.example)");
    assert_eq!(rule("", "Ana \"Lee\"", "has:attachment").gmail(), "from:(\"Ana Lee\") has:attachment");
    assert_eq!(rule(" ", "", "").gmail(), "");
}

#[test]
fn unread_query_ors_the_rules() {
    let rules = json!([{"category": "primary"}, {"from": "bo@y.example", "query": "urgent"}]);
    let notify = Notify::parse("rules", Some(&rules)).unwrap();
    assert_eq!(
        notify.unread_query().unwrap(),
        "is:unread ((category:personal) OR (from:(bo@y.example) urgent))"
    );
    assert_eq!(Notify::parse("all", None).unwrap().unread_query().unwrap(), "is:unread");
    assert_eq!(Notify::parse("off", Some(&rules)).unwrap().unread_query(), None);
    assert_eq!(Notify::parse("rules", Some(&json!([]))).unwrap().watch(), Watch::Nothing);
}

#[test]
fn an_empty_rule_watches_everything() {
    let notify = Notify::parse("rules", Some(&json!([{"category": "social"}, {}]))).unwrap();
    assert_eq!(notify.watch(), Watch::Everything);
    assert_eq!(notify.verdict(|q| q.is_empty()), Some(1));
}

#[test]
fn verdict_takes_the_first_matching_rule() {
    let notify = Notify::parse("rules", Some(&json!([{"category": "social"}, {"from": "x"}]))).unwrap();
    assert_eq!(notify.verdict(|q| q.starts_with("from")), Some(1));
    assert_eq!(notify.verdict(|_| false), None);
    assert_eq!(Notify::parse("all", None).unwrap().verdict(|_| false), Some(-1));
    assert!(Notify::parse("loud", None).is_err());
}
