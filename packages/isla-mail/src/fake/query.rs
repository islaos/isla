//! The Gmail search subset fake mode understands: `from:`, `to:`,
//! `subject:`, `is:unread|read|starred|important`, `category:`,
//! `has:attachment`, `in:<box>`, bare words and quoted phrases, each
//! negated by a leading `-`; terms are ANDed.

use super::state::Mail;

/// Splits on spaces outside quotes and parentheses, which it keeps.
fn terms(query: &str) -> Vec<String> {
    let mut out = Vec::new();
    let (mut term, mut depth, mut quoted) = (String::new(), 0i32, false);
    for c in query.chars() {
        match c {
            '"' => quoted = !quoted,
            '(' if !quoted => depth += 1,
            ')' if !quoted => depth -= 1,
            c if c.is_whitespace() && !quoted && depth <= 0 => {
                if !term.is_empty() {
                    out.push(std::mem::take(&mut term));
                }
                continue;
            }
            _ => {}
        }
        term.push(c);
    }
    if !term.is_empty() {
        out.push(term);
    }
    out
}

/// A value without its quotes and parentheses, lowercase.
fn bare(value: &str) -> String {
    value.chars().filter(|c| !matches!(c, '"' | '(' | ')')).collect::<String>().trim().to_lowercase()
}

fn contains(haystack: &str, needle: &str) -> bool {
    haystack.to_lowercase().contains(needle)
}

/// Whether `mail` matches every term of `query` ("" matches all).
pub fn matches(mail: &Mail, query: &str) -> bool {
    terms(query).iter().all(|term| match term.strip_prefix('-') {
        Some(negated) if !negated.is_empty() => !term_matches(mail, negated),
        _ => term_matches(mail, term),
    })
}

fn term_matches(mail: &Mail, term: &str) -> bool {
    let Some((key, value)) = term.split_once(':').filter(|(k, _)| !k.contains('"')) else {
        return words(mail, &bare(term));
    };
    let value = bare(value);
    match key.to_ascii_lowercase().as_str() {
        "from" => contains(&mail.from.name, &value) || contains(&mail.from.email, &value),
        "to" => {
            mail.to.iter().chain(&mail.cc).any(|p| contains(&p.name, &value) || contains(&p.email, &value))
        }
        "subject" => contains(&mail.subject, &value),
        "category" => mail.category == value || (value == "personal" && mail.category == "primary"),
        "has" => value == "attachment" && mail.files.iter().any(|f| !f.inline),
        "in" => mail.in_box(&value),
        "label" => mail.labels.iter().any(|l| l.to_lowercase() == value),
        "is" => match value.as_str() {
            "unread" => mail.unread,
            "read" => !mail.unread,
            "starred" => mail.starred,
            "important" => mail.important,
            _ => false,
        },
        _ => words(mail, &bare(term)),
    }
}

/// A bare word or phrase: in the subject, the body or the sender.
fn words(mail: &Mail, needle: &str) -> bool {
    needle.is_empty()
        || [&mail.subject, &mail.text, &mail.from.name, &mail.from.email].iter().any(|h| contains(h, needle))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fake::state::File;
    use crate::model::Person;

    fn mail() -> Mail {
        Mail {
            from: Person::new("Ana Lee", "ana@x.example"),
            subject: "Lake weekend plan".into(),
            text: "Bring the itinerary".into(),
            unread: true,
            category: "primary".into(),
            labels: vec!["inbox".into(), "Travel".into()],
            files: vec![File { name: "a.pdf".into(), ..File::default() }],
            ..Mail::default()
        }
    }

    #[test]
    fn keys_and_words_are_anded() {
        let m = mail();
        for query in [
            "",
            "from:ana",
            "from:(Ana Lee)",
            "from:\"ana lee\" is:unread",
            "category:primary itinerary",
            "subject:weekend has:attachment",
            "\"lake weekend\"",
            "in:inbox label:travel",
            "-is:starred",
        ] {
            assert!(matches(&m, query), "{query}");
        }
        for query in
            ["from:bo", "is:read", "category:social", "lake boat", "is:starred", "-from:ana", "in:sent"]
        {
            assert!(!matches(&m, query), "{query}");
        }
    }

    #[test]
    fn rule_queries_parse() {
        let m = mail();
        assert!(matches(&m, "category:personal from:(ana@x.example)"));
        assert!(!matches(&m, "category:primary from:(bo@x.example)"));
    }
}
