//! Tests of thread grouping and list paging.

use super::*;

fn row(uid: u32, thread: &str, from: &str, date: i64) -> Row {
    Row {
        uid,
        thread: thread.into(),
        id: format!("m{uid}"),
        from: Person::new(from, &format!("{from}@x.example")),
        subject: format!("s{uid}"),
        snippet: format!("snippet {uid}"),
        date,
        unread: uid == 2,
        ..Row::default()
    }
}

fn sample() -> Vec<Row> {
    vec![row(1, "a", "ann", 10), row(2, "b", "bob", 20), row(3, "a", "me", 30), row(4, "c", "cat", 40)]
}

#[test]
fn groups_newest_thread_first_with_its_newest_snippet() {
    let grouped = group(&sample(), "acc", "me@x.example");
    let ids: Vec<&str> = grouped.iter().map(|g| g.thread.id.as_str()).collect();
    assert_eq!(ids, ["c", "a", "b"]);
    let a = &grouped[1].thread;
    assert_eq!((a.count, a.subject.as_str(), a.snippet.as_str()), (2, "s1", "snippet 3"));
    assert_eq!(a.people[0].name, "me");
    assert_eq!(a.people[1].name, "ann");
    assert!(grouped[2].thread.unread && !a.unread);
}

#[test]
fn pages_never_repeat_a_thread() {
    let rows = sample();
    let (first, cursor, more) = page(group(&rows, "acc", ""), "", 2);
    assert_eq!(first.iter().map(|t| t.id.as_str()).collect::<Vec<_>>(), ["c", "a"]);
    assert!(more);
    assert_eq!(cursor, "2");
    // Thread a's older message (uid 1) is below the cursor but its
    // newest is above, so it is not listed again.
    let (second, cursor, more) = page(group(&rows, "acc", ""), &cursor, 2);
    assert_eq!(second.iter().map(|t| t.id.as_str()).collect::<Vec<_>>(), ["b"]);
    assert!(!more && cursor.is_empty());
}

#[test]
fn candidates_are_distinct_and_below_the_cursor() {
    let pairs: Vec<(u32, String)> =
        [(9, "x"), (8, "y"), (7, "x"), (6, "z"), (5, "w")].iter().map(|(u, t)| (*u, t.to_string())).collect();
    assert_eq!(candidates(&pairs, "", 3), ["x", "y", "z"]);
    assert_eq!(candidates(&pairs, "7", 2), ["x", "z"]);
}
