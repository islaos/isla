//! Box roles, categories and the small helpers over people and bodies.

use super::Person;

/// The box roles, in the order `boxes` lists them (user labels follow).
pub const ROLES: &[&str] = &["inbox", "starred", "important", "sent", "drafts", "spam", "trash", "all"];

/// The inbox categories, as `list`'s `category` and Gmail's `category:`.
pub const CATEGORIES: &[&str] = &["primary", "social", "promotions", "updates", "forums"];

/// Gmail's search term for a category: Primary is `category:personal`,
/// which (unlike `category:primary`) also matches with the tabs off.
pub fn category_term(category: &str) -> String {
    let category = category.trim().to_ascii_lowercase();
    let name = if category == "primary" { "personal" } else { category.as_str() };
    format!("category:{name}")
}

/// A box's display name: the role's English name or the label.
pub fn role_name(id: &str) -> String {
    let names = [
        ("inbox", "Inbox"),
        ("starred", "Starred"),
        ("important", "Important"),
        ("sent", "Sent"),
        ("drafts", "Drafts"),
        ("spam", "Spam"),
        ("trash", "Trash"),
        ("all", "All Mail"),
    ];
    names
        .iter()
        .find(|(r, _)| *r == id)
        .map_or_else(|| id.trim_start_matches("label:").to_owned(), |(_, n)| n.to_string())
}

/// The people seen (`me` left out) matching `needle` by name or address,
/// most seen first, 8 at most.
pub fn rank_people<'a>(people: impl IntoIterator<Item = &'a Person>, me: &str, needle: &str) -> Vec<Person> {
    let needle = needle.to_lowercase();
    let mut seen: Vec<(Person, usize)> = Vec::new();
    for person in people {
        if person.email.is_empty() || person.email.eq_ignore_ascii_case(me) {
            continue;
        }
        match seen.iter_mut().find(|(p, _)| p.email.eq_ignore_ascii_case(&person.email)) {
            Some((_, n)) => *n += 1,
            None => seen.push((person.clone(), 1)),
        }
    }
    seen.retain(|(p, _)| p.name.to_lowercase().contains(&needle) || p.email.to_lowercase().contains(&needle));
    seen.sort_by(|a, b| b.1.cmp(&a.1).then_with(|| a.0.email.cmp(&b.0.email)));
    seen.into_iter().take(8).map(|(p, _)| p).collect()
}

/// The snippet a body gives: whitespace collapsed, at most 200 characters.
pub fn snippet(text: &str) -> String {
    let mut out = String::new();
    for word in text.split_whitespace() {
        if word.starts_with('>') {
            continue;
        }
        if !out.is_empty() {
            out.push(' ');
        }
        out.push_str(word);
        if out.chars().count() >= 200 {
            return out.chars().take(200).collect();
        }
    }
    out
}
