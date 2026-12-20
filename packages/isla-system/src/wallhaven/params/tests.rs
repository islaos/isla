// Tests of the Wallhaven search parameters.

use super::*;

fn search(line: &str) -> Result<Search, String> {
    parse(&Req::parse(line).unwrap())
}

#[test]
fn defaults_when_absent() {
    let s = search(r#"{"cmd":"wallhavenSearch"}"#).unwrap();
    assert_eq!(s.query(false), "categories=111&purity=100&sorting=date_added&order=desc&page=1");
}

#[test]
fn refuses_bad_arguments() {
    for bad in [
        r#""sorting":"best""#,
        r#""order":"up""#,
        r#""categories":"000""#,
        r#""purity":"1011""#,
        r#""purity":"1a0""#,
        r#""atleast":"1920""#,
        r#""atleast":"1x1080""#,
        r#""resolutions":"1920x1080,""#,
        r#""ratios":"16x9,wide""#,
        r#""ratios":"169x9""#,
        r#""topRange":"2w""#,
        r#""seed":"abc""#,
        r#""seed":"abc-12""#,
        r#""page":0"#,
        r#""page":10000"#,
        r#""page":"2""#,
        r#""q":5"#,
    ] {
        assert!(search(&format!(r#"{{"cmd":"wallhavenSearch",{bad}}}"#)).is_err(), "{bad}");
    }
    let long = "a".repeat(201);
    assert!(search(&format!(r#"{{"cmd":"wallhavenSearch","q":"{long}"}}"#)).is_err());
}

#[test]
fn the_nsfw_bit_needs_a_key() {
    let s = search(r#"{"cmd":"wallhavenSearch","purity":"111"}"#).unwrap();
    assert!(s.query(false).contains("purity=110"));
    assert!(s.query(true).contains("purity=111"));
    let only = search(r#"{"cmd":"wallhavenSearch","purity":"001"}"#).unwrap();
    assert!(only.query(false).contains("purity=100"));
    assert!(only.query(true).contains("purity=001"));
}

#[test]
fn resolutions_win_over_atleast() {
    let both = r#"{"cmd":"wallhavenSearch","atleast":"2560x1440","resolutions":"1920x1080,3840x2160"}"#;
    let query = search(both).unwrap().query(false);
    assert!(query.contains("resolutions=1920x1080,3840x2160"));
    assert!(!query.contains("atleast"));
    let query = search(r#"{"cmd":"wallhavenSearch","atleast":"2560x1440"}"#).unwrap().query(false);
    assert!(query.contains("atleast=2560x1440"));
}

#[test]
fn seed_only_with_random_and_range_only_with_toplist() {
    let line = r#"{"cmd":"wallhavenSearch","sorting":"views","seed":"AbC123","topRange":"1M"}"#;
    let query = search(line).unwrap().query(false);
    assert!(!query.contains("seed") && !query.contains("topRange"));
    let line = r#"{"cmd":"wallhavenSearch","sorting":"random","seed":"AbC123","page":2}"#;
    assert!(search(line).unwrap().query(false).ends_with("seed=AbC123&page=2"));
    let line = r#"{"cmd":"wallhavenSearch","sorting":"toplist","topRange":"1M"}"#;
    assert!(search(line).unwrap().query(false).contains("topRange=1M"));
}

#[test]
fn the_query_is_encoded() {
    let s = search(r#"{"cmd":"wallhavenSearch","q":"ocean &page=9","ratios":"16x9,portrait"}"#).unwrap();
    assert!(s.query(false).starts_with("q=ocean%20%26page%3D9&"));
    assert!(s.query(false).contains("ratios=16x9,portrait"));
}
