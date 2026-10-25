//! The island's event list: the shown events sorted by day, all day first,
//! then by start and title (the island's locale collation), ties by key,
//! and the overlaps between timed ones, found with one sweep.

use std::cmp::Ordering;
use std::sync::LazyLock;

use icu_collator::options::CollatorOptions;
use icu_collator::{Collator, CollatorBorrowed, CollatorPreferences};

use super::item::Item;
use super::time::zone::Zone;

/// QML's `String.localeCompare` is ICU's collation (QCollator) for the
/// locale; root's order is English's and Portuguese's.
static COLLATOR: LazyLock<Option<CollatorBorrowed<'static>>> = LazyLock::new(|| {
    Collator::try_new(CollatorPreferences::default(), CollatorOptions::default())
        .inspect_err(|error| eprintln!("isla-calendar: no collator: {error}"))
        .ok()
});

#[derive(Default)]
pub struct Merged {
    pub items: Vec<Item>,
    /// Per item index (ascending), the indices of the items it overlaps,
    /// in the timed order; only items with some.
    pub overlaps: Vec<(usize, Vec<usize>)>,
}

fn title_order(a: &str, b: &str) -> Ordering {
    COLLATOR.as_ref().map_or_else(|| a.cmp(b), |c| c.compare(a, b))
}

/// `shape.js` `merge`'s comparator: local day of the start, all day first,
/// start, title; `day_*` are the items' `Zone::day_of` their start.
pub fn compare(a: &Item, day_a: i64, b: &Item, day_b: i64) -> Ordering {
    day_a
        .cmp(&day_b)
        .then(b.all_day.cmp(&a.all_day))
        .then(a.start.cmp(&b.start))
        .then_with(|| title_order(&a.title, &b.title))
}

/// `visible` in the island's order, merged; events the comparator ties
/// go by key, so the order never depends on the sort.
pub fn merge(visible: Vec<Item>, zone: &Zone) -> Merged {
    let days: Vec<i64> = visible.iter().map(|e| zone.day_of(e.start)).collect();
    let mut order: Vec<usize> = (0..visible.len()).collect();
    order.sort_by(|&a, &b| {
        compare(&visible[a], days[a], &visible[b], days[b]).then_with(|| visible[a].key.cmp(&visible[b].key))
    });
    let mut slots: Vec<Option<Item>> = visible.into_iter().map(Some).collect();
    let items: Vec<Item> = order.iter().filter_map(|&i| slots[i].take()).collect();
    let overlaps = overlaps(&items);
    Merged { items, overlaps }
}

/// The timed events by start (a stable sort of the merged list's
/// blocking ones), then a sweep: an earlier event stays active while it
/// ends after the current one starts, and pairs with it. Linear in events
/// and pairs.
fn overlaps(items: &[Item]) -> Vec<(usize, Vec<usize>)> {
    let mut timed: Vec<usize> = (0..items.len()).filter(|&i| items[i].blocks()).collect();
    timed.sort_by_key(|&i| items[i].start);
    let mut lists: Vec<Vec<usize>> = vec![Vec::new(); timed.len()];
    let mut active: Vec<usize> = Vec::new();
    for (j, &event) in timed.iter().enumerate() {
        let start = items[event].start;
        active.retain(|&i| start < items[timed[i]].end);
        for &i in &active {
            lists[i].push(j);
            lists[j].push(i);
        }
        active.push(j);
    }
    let mut out: Vec<(usize, Vec<usize>)> = lists
        .into_iter()
        .enumerate()
        .filter(|(_, list)| !list.is_empty())
        .map(|(t, list)| (timed[t], list.into_iter().map(|j| timed[j]).collect()))
        .collect();
    out.sort_unstable_by_key(|(i, _)| *i);
    out
}
