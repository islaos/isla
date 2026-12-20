// Tests of proto.

use super::split_parts;
use serde_json::{Value, json};

fn items(n: usize) -> Vec<Value> {
    (0..n).map(|i| json!(i)).collect()
}

/// The parts then the rest are the items in order, every part a whole
/// page and the rest never empty unless there were no items.
#[test]
fn parts_then_rest_are_the_items_in_order() {
    for (n, page, parts, rest) in
        [(0, 3, 0, 0), (2, 3, 0, 2), (3, 3, 0, 3), (4, 3, 1, 1), (6, 3, 1, 3), (7, 3, 2, 1)]
    {
        let (got, last) = split_parts(items(n), page);
        assert_eq!((got.len(), last.len()), (parts, rest), "{n} items, page {page}");
        assert!(got.iter().all(|p| p.len() == page));
        let joined: Vec<Value> = got.into_iter().flatten().chain(last).collect();
        assert_eq!(joined, items(n));
    }
}

#[test]
fn a_page_of_zero_sends_the_reply_whole() {
    let (parts, rest) = split_parts(items(5), 0);
    assert!(parts.is_empty());
    assert_eq!(rest.len(), 5);
}
