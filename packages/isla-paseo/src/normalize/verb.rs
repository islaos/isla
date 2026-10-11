//! What a running agent does now, in a few words ("Editing theme.ts"),
//! from its latest timeline item (`agent_stream` `timeline` events).

use serde_json::Value;

use super::str_of;

fn file(path: &str) -> &str {
    path.trim_end_matches('/').rsplit('/').next().unwrap_or(path)
}

/// The command's first three words, the program without its path
/// ("npx vitest run", "cargo test orders"); env assignments skipped.
fn program(command: &str) -> String {
    let mut words = command.split_whitespace().skip_while(|w| w.contains('=') && !w.starts_with('-'));
    let first = words.next().map(|w| file(w.trim_start_matches(['(', '{', '[', '"', '\'']))).unwrap_or("");
    std::iter::once(first).chain(words.take(2)).collect::<Vec<_>>().join(" ")
}

fn host(url: &str) -> &str {
    let rest = url.split_once("://").map_or(url, |(_, r)| r);
    rest.split('/').next().unwrap_or(rest)
}

/// The verb for one tool call's detail.
fn tool(detail: &Value) -> Option<String> {
    let field = |key: &str| str_of(detail, key).unwrap_or("");
    let text = match str_of(detail, "type")? {
        "read" => format!("Reading {}", file(field("filePath"))),
        "edit" | "write" => format!("Editing {}", file(field("filePath"))),
        "search" => format!("Searching {}", field("query")),
        "fetch" => format!("Fetching {}", host(field("url"))),
        "shell" => format!("Running {}", program(field("command"))),
        "sub_agent" => "Running an agent".to_owned(),
        "plan" => "Planning".to_owned(),
        "plain_text" => str_of(detail, "label").unwrap_or("Working").to_owned(),
        _ => return None,
    };
    Some(text.trim_end().to_owned())
}

/// The verb a timeline item gives, or None when it says nothing new (a
/// finished tool call, a todo list, a user message).
pub fn verb(item: &Value) -> Option<String> {
    match str_of(item, "type")? {
        "reasoning" => Some("Thinking".to_owned()),
        "assistant_message" => Some("Writing the reply".to_owned()),
        "tool_call" if str_of(item, "status") == Some("running") => item.get("detail").and_then(tool),
        _ => None,
    }
}
