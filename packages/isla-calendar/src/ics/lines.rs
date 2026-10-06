//! iCalendar content lines: unfolding, `NAME;PARAM=v:value` splitting,
//! TEXT unescaping and the VEVENT components (nested VALARM skipped).

/// One content line.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Prop {
    /// Upper case.
    pub name: String,
    /// Names upper case, values unquoted.
    pub params: Vec<(String, String)>,
    pub value: String,
}

impl Prop {
    pub fn param(&self, key: &str) -> Option<&str> {
        self.params.iter().find(|(k, _)| k == key).map(|(_, v)| v.as_str())
    }

    /// The value as TEXT.
    pub fn text(&self) -> String {
        unescape(&self.value)
    }
}

/// Joins folded lines (a line starting with a space or a tab continues the
/// one before it); accepts CRLF and LF.
pub fn unfold(text: &str) -> Vec<String> {
    let mut lines: Vec<String> = Vec::new();
    for raw in text.split('\n') {
        let raw = raw.strip_suffix('\r').unwrap_or(raw);
        match (raw.strip_prefix([' ', '\t']), lines.last_mut()) {
            (Some(rest), Some(last)) => last.push_str(rest),
            _ if raw.is_empty() => {}
            _ => lines.push(raw.to_owned()),
        }
    }
    lines
}

/// Splits one unfolded line; `None` when it has no `:`.
pub fn prop(line: &str) -> Option<Prop> {
    let mut quoted = false;
    let mut parts: Vec<&str> = Vec::new();
    let mut from = 0;
    for (i, c) in line.char_indices() {
        match c {
            '"' => quoted = !quoted,
            ';' if !quoted => {
                parts.push(&line[from..i]);
                from = i + 1;
            }
            ':' if !quoted => {
                parts.push(&line[from..i]);
                let value = line[i + 1..].to_owned();
                let name = parts.first()?.to_ascii_uppercase();
                let params = parts[1..].iter().filter_map(|p| param(p)).collect();
                return Some(Prop { name, params, value });
            }
            _ => {}
        }
    }
    None
}

fn param(text: &str) -> Option<(String, String)> {
    let (key, value) = text.split_once('=')?;
    let value = value.strip_prefix('"').and_then(|v| v.strip_suffix('"')).unwrap_or(value);
    Some((key.to_ascii_uppercase(), value.to_owned()))
}

/// TEXT escapes: `\n` `\N` newline, `\,` `\;` `\\`.
pub fn unescape(value: &str) -> String {
    let mut out = String::with_capacity(value.len());
    let mut chars = value.chars();
    while let Some(c) = chars.next() {
        if c != '\\' {
            out.push(c);
            continue;
        }
        match chars.next() {
            Some('n' | 'N') => out.push('\n'),
            Some(other) => out.push(other),
            None => out.push('\\'),
        }
    }
    out
}

/// The properties of every VEVENT, in order; components nested in a
/// VEVENT (VALARM) are left out. Errs when the text is no VCALENDAR.
pub fn vevents(text: &str) -> anyhow::Result<Vec<Vec<Prop>>> {
    let lines = unfold(text);
    if !lines.first().is_some_and(|l| l.trim().eq_ignore_ascii_case("BEGIN:VCALENDAR")) {
        anyhow::bail!("not an iCalendar file");
    }
    let mut events = Vec::new();
    let mut current: Option<Vec<Prop>> = None;
    let mut depth = 0usize;
    for line in &lines {
        let Some(p) = prop(line) else { continue };
        let value = p.value.trim().to_ascii_uppercase();
        match (p.name.as_str(), current.is_some()) {
            ("BEGIN", false) if value == "VEVENT" => current = Some(Vec::new()),
            ("BEGIN", true) => depth += 1,
            ("END", true) if depth > 0 => depth -= 1,
            ("END", true) if value == "VEVENT" => events.extend(current.take()),
            (_, true) if depth == 0 => current.as_mut().into_iter().for_each(|props| props.push(p.clone())),
            _ => {}
        }
    }
    Ok(events)
}
