//! Natural name order: "file 2" before "file 10", case aside, text by the locale's collation; a total order.

use std::cmp::Ordering;
use std::sync::LazyLock;

use icu_collator::options::CollatorOptions;
use icu_collator::{CollatorBorrowed, CollatorPreferences};
use icu_locale_core::Locale;

/// A run of a lower-cased name: ASCII digits, or anything else.
#[derive(Debug, PartialEq, Eq)]
pub enum Chunk {
    Digits(String),
    Text(String),
}

/// A name as natural order reads it: its runs, and the name itself for
/// the last tiebreak.
pub struct Name {
    pub runs: Vec<Chunk>,
    raw: String,
}

impl Name {
    pub fn new(name: &str) -> Name {
        Name { runs: chunks(name), raw: name.to_owned() }
    }
}

/// How text runs compare: by the locale's ICU collation, or, in the C and
/// POSIX locales (and with none set), by UTF-16 code units, as Qt's
/// `localeCompare` does there.
pub enum Collation {
    Icu(Box<CollatorBorrowed<'static>>),
    Units,
}

impl Collation {
    /// The collation of a POSIX locale name such as `en_US.UTF-8`; ICU's
    /// root collation for a name ICU does not know.
    pub fn of(posix: &str) -> Collation {
        let tag = posix.split(['.', '@']).next().unwrap_or("").replace('_', "-");
        if tag.is_empty() || tag == "C" || tag == "POSIX" {
            return Collation::Units;
        }
        let prefs = Locale::try_from_str(&tag).map(|l| CollatorPreferences::from(&l)).unwrap_or_default();
        CollatorBorrowed::try_new(prefs, CollatorOptions::default())
            .or_else(|_| {
                CollatorBorrowed::try_new(CollatorPreferences::default(), CollatorOptions::default())
            })
            .map_or(Collation::Units, |c| Collation::Icu(Box::new(c)))
    }

    pub fn compare(&self, a: &str, b: &str) -> Ordering {
        match self {
            Collation::Icu(collator) => collator.compare(a, b),
            Collation::Units => a.encode_utf16().cmp(b.encode_utf16()),
        }
    }
}

/// The session's collation, from the first of `LC_ALL`, `LC_COLLATE` and
/// `LANG` that is set, as Qt picks it.
pub static SESSION: LazyLock<Collation> = LazyLock::new(|| {
    let name = ["LC_ALL", "LC_COLLATE", "LANG"]
        .into_iter()
        .filter_map(|k| std::env::var(k).ok())
        .find(|v| !v.is_empty())
        .unwrap_or_default();
    Collation::of(&name)
});

/// `name` lower-cased one character at a time (no final-sigma rule, as
/// Qt's `toLowerCase`) and cut into digit and non-digit runs.
pub fn chunks(name: &str) -> Vec<Chunk> {
    let lower: String = name.chars().flat_map(char::to_lowercase).collect();
    let mut out = Vec::new();
    let mut rest = lower.as_str();
    while let Some(first) = rest.chars().next() {
        let digits = first.is_ascii_digit();
        let end = rest.find(|c: char| c.is_ascii_digit() != digits).unwrap_or(rest.len());
        let run = rest[..end].to_owned();
        out.push(if digits { Chunk::Digits(run) } else { Chunk::Text(run) });
        rest = &rest[end..];
    }
    if out.is_empty() {
        out.push(Chunk::Text(String::new()));
    }
    out
}

/// Two digit runs by value, leading zeros aside; exact at any length.
pub fn numeric(a: &str, b: &str) -> Ordering {
    let a = a.trim_start_matches('0');
    let b = b.trim_start_matches('0');
    a.len().cmp(&b.len()).then_with(|| a.cmp(b))
}

/// Two runs: numbers by value, text by collation. Only ASCII digits make a
/// number (`٣`, `３` are text), and a text run sits below every number when
/// it collates before "0" (space, punctuation), above every number
/// otherwise, so no number and text can form a cycle.
fn run(x: &Chunk, y: &Chunk, collation: &Collation) -> Ordering {
    let below_numbers = |t: &str| collation.compare(t, "0") == Ordering::Less;
    match (x, y) {
        (Chunk::Digits(x), Chunk::Digits(y)) => numeric(x, y),
        (Chunk::Text(x), Chunk::Text(y)) => collation.compare(x, y),
        (Chunk::Digits(_), Chunk::Text(t)) => {
            if below_numbers(t) {
                Ordering::Greater
            } else {
                Ordering::Less
            }
        }
        (Chunk::Text(t), Chunk::Digits(_)) => {
            if below_numbers(t) {
                Ordering::Less
            } else {
                Ordering::Greater
            }
        }
    }
}

/// Run by run, then the name with fewer runs first; between names equal so
/// far, fewer leading zeros in the first numbers that differ in them, and
/// last the names' UTF-16 code units, so distinct names never tie.
pub fn compare(a: &Name, b: &Name, collation: &Collation) -> Ordering {
    let pairs = || a.runs.iter().zip(&b.runs);
    pairs()
        .map(|(x, y)| run(x, y, collation))
        .find(|o| o.is_ne())
        .unwrap_or_else(|| a.runs.len().cmp(&b.runs.len()))
        .then_with(|| {
            pairs()
                .find_map(|pair| match pair {
                    (Chunk::Digits(x), Chunk::Digits(y)) if x.len() != y.len() => Some(x.len().cmp(&y.len())),
                    _ => None,
                })
                .unwrap_or(Ordering::Equal)
        })
        .then_with(|| a.raw.encode_utf16().cmp(b.raw.encode_utf16()))
}
