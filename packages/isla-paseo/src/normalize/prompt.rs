//! A pending permission request (`AgentPermissionRequest`) as the prompt
//! PROTOCOL.md describes: its kind, what it touches, the reason, the plan,
//! the questions and the actions, with the app's defaults when the
//! provider sends none (`view.tsx` PermissionRequestCard).

use serde_json::{Value, json};

use super::str_of;

/// The provider's actions, else Deny plus Allow (Implement for a plan).
/// A question has none: it is answered or dismissed.
pub fn actions(request: &Value) -> Vec<Value> {
    let kind = str_of(request, "kind").unwrap_or("tool");
    if kind == "question" {
        return Vec::new();
    }
    if let Some(list) = request.get("actions").and_then(Value::as_array).filter(|l| !l.is_empty()) {
        return list
            .iter()
            .map(|a| {
                json!({
                    "id": str_of(a, "id").unwrap_or(""),
                    "label": str_of(a, "label").unwrap_or(""),
                    "behavior": str_of(a, "behavior").unwrap_or("deny"),
                    "variant": str_of(a, "variant").unwrap_or("secondary"),
                })
            })
            .collect();
    }
    let allow = if kind == "plan" { "Implement" } else { "Allow" };
    vec![
        json!({ "id": "reject", "label": "Deny", "behavior": "deny", "variant": "danger" }),
        json!({ "id": "accept", "label": allow, "behavior": "allow", "variant": "primary" }),
    ]
}

/// `input.questions` read like the app's `parseQuestionFormQuestions`.
pub fn questions(request: &Value) -> Vec<Value> {
    let Some(list) = request.get("input").and_then(|i| i.get("questions")).and_then(Value::as_array) else {
        return Vec::new();
    };
    list.iter()
        .filter_map(|q| {
            let text = str_of(q, "question")?;
            let options: Vec<Value> = q
                .get("options")
                .and_then(Value::as_array)
                .map(|o| {
                    o.iter()
                        .filter_map(|opt| {
                            let label = str_of(opt, "label")?;
                            Some(json!({ "label": label, "description": str_of(opt, "description").unwrap_or("") }))
                        })
                        .collect()
                })
                .unwrap_or_default();
            let flag = |key: &str| q.get(key).and_then(Value::as_bool) == Some(true);
            let other = flag("allowOther") || flag("isOther") || options.is_empty();
            Some(json!({
                "text": text,
                "header": str_of(q, "header").unwrap_or(text),
                "options": options,
                "multi": flag("multiSelect"),
                "other": other,
                "empty": flag("allowEmpty"),
                "placeholder": str_of(q, "placeholder").unwrap_or(""),
            }))
        })
        .collect()
}

/// What the request touches and the prompt's kind: a shell command, a
/// file, a URL, a search, or the request's own title.
fn subject(request: &Value) -> (&'static str, String) {
    let kind = str_of(request, "kind").unwrap_or("tool");
    match kind {
        "question" => return ("question", String::new()),
        "plan" => return ("plan", String::new()),
        "mode" => return ("mode", str_of(request, "title").unwrap_or("").to_owned()),
        _ => {}
    }
    let detail = request.get("detail").cloned().unwrap_or(Value::Null);
    let field = |key: &str| str_of(&detail, key).unwrap_or("").to_owned();
    match str_of(&detail, "type") {
        Some("shell") => ("command", field("command")),
        Some("edit") | Some("write") => ("edit", field("filePath")),
        Some("read") => ("read", field("filePath")),
        Some("fetch") => ("fetch", field("url")),
        Some("search") => ("search", field("query")),
        _ => ("tool", str_of(request, "title").or_else(|| str_of(request, "name")).unwrap_or("").to_owned()),
    }
}

/// The plan's text: `metadata.planText`, else `input.plan`.
fn plan(request: &Value) -> &str {
    request
        .get("metadata")
        .and_then(|m| str_of(m, "planText"))
        .or_else(|| request.get("input").and_then(|i| str_of(i, "plan")))
        .unwrap_or("")
}

pub fn prompt(agent_id: &str, request: &Value) -> Value {
    let (kind, detail) = subject(request);
    json!({
        "id": str_of(request, "id").unwrap_or(""),
        "agentId": agent_id,
        "kind": kind,
        "name": str_of(request, "name").unwrap_or(""),
        "title": str_of(request, "title").unwrap_or(""),
        "detail": detail,
        "reason": str_of(request, "description").unwrap_or(""),
        "plan": plan(request),
        "questions": questions(request),
        "actions": actions(request),
    })
}
