//! The id map: each id a search returned, with what its thumb (and maybe
//! its download) is fetched from, kept across searches and trimmed oldest
//! first past its cap.

use std::collections::HashMap;

/// The map's cap: past it, the ids seen longest ago go.
pub const MAX_IDS: usize = 5000;

pub struct Ids<T> {
    /// id -> value and when a search last returned it.
    map: HashMap<String, (T, u64)>,
    clock: u64,
}

impl<T> Default for Ids<T> {
    fn default() -> Self {
        Ids { map: HashMap::new(), clock: 0 }
    }
}

impl<T> Ids<T> {
    pub fn get(&self, id: &str) -> Option<&T> {
        self.map.get(id).map(|(value, _)| value)
    }

    /// Adds (or refreshes) a page's ids. An id always maps to the same
    /// URLs, so nothing is cleared when a new search starts: two searches
    /// finishing out of order both stay resolvable. Past `cap`, the ids
    /// seen longest ago go.
    pub fn remember(&mut self, urls: Vec<(String, T)>, cap: usize) {
        self.clock += 1;
        for (id, urls) in urls {
            self.map.insert(id, (urls, self.clock));
        }
        if self.map.len() <= cap {
            return;
        }
        let mut seen: Vec<u64> = self.map.values().map(|(_, at)| *at).collect();
        let excess = self.map.len() - cap;
        let (_, cutoff, _) = seen.select_nth_unstable(excess - 1);
        let cutoff = *cutoff;
        let mut dropped = 0;
        // Ties at the cutoff: drop only as many as the excess.
        self.map.retain(|_, (_, at)| {
            let keep = *at > cutoff || (*at == cutoff && dropped >= excess);
            if !keep {
                dropped += 1;
            }
            keep
        });
    }
}

#[cfg(test)]
mod tests {
    use super::Ids;
    use crate::wallhaven::Urls;

    fn page(ids: &[&str]) -> Vec<(String, Urls)> {
        ids.iter()
            .map(|id| (id.to_string(), Urls { thumb: format!("t/{id}"), full: format!("f/{id}") }))
            .collect()
    }

    #[test]
    fn a_new_search_keeps_the_ids_of_one_shown_before() {
        let mut ids = Ids::default();
        // Latest's reply lands first, then Top's (the one dropped as stale).
        ids.remember(page(&["latest1", "latest2"]), 10);
        ids.remember(page(&["top1", "top2"]), 10);
        assert_eq!(ids.get("latest1").map(|u| u.full.as_str()), Some("f/latest1"));
        assert!(ids.get("top2").is_some());
    }

    #[test]
    fn past_the_cap_the_oldest_ids_go() {
        let mut ids = Ids::default();
        ids.remember(page(&["a", "b", "c"]), 4);
        ids.remember(page(&["d", "e"]), 4);
        assert_eq!(ids.map.len(), 4);
        assert!(ids.get("d").is_some() && ids.get("e").is_some());
        // One of the first page went, no more.
        assert_eq!(["a", "b", "c"].iter().filter(|id| ids.get(id).is_some()).count(), 2);
    }

    #[test]
    fn an_id_returned_again_is_young_again() {
        let mut ids = Ids::default();
        ids.remember(page(&["a", "b"]), 3);
        ids.remember(page(&["a", "c"]), 3);
        ids.remember(page(&["d"]), 3);
        assert!(ids.get("b").is_none(), "b was seen longest ago");
        assert!(ids.get("a").is_some());
    }
}
