//! The daemon's agent snapshot (and its project placement) as the agent
//! PROTOCOL.md describes: title, provider, state bucket, where it runs,
//! its orchestrator, when its turn started, what it does and its prompts.

pub mod prompt;
pub mod verb;

#[cfg(test)]
mod tests;

use serde_json::{Value, json};

/// The orchestrator label (Paseo's `agent-labels.ts`).
pub const PARENT_LABEL: &str = "paseo.parent-agent-id";

pub fn str_of<'a>(value: &'a Value, key: &str) -> Option<&'a str> {
    value.get(key).and_then(Value::as_str).filter(|s| !s.is_empty())
}

/// RFC 3339 (the daemon's `toISOString`) to Unix ms; null when absent.
pub fn ms_of(value: &Value, key: &str) -> Value {
    str_of(value, key).and_then(parse_iso).map_or(Value::Null, Value::from)
}

/// `2026-10-11T06:21:23.005Z` to Unix ms (UTC only, as the daemon writes).
pub fn parse_iso(text: &str) -> Option<i64> {
    let b = text.as_bytes();
    if b.len() < 19 || b[4] != b'-' || b[10] != b'T' {
        return None;
    }
    let num = |from: usize, to: usize| text.get(from..to)?.parse::<i64>().ok();
    let (y, mo, d) = (num(0, 4)?, num(5, 7)?, num(8, 10)?);
    let (h, mi, s) = (num(11, 13)?, num(14, 16)?, num(17, 19)?);
    let millis = match text.get(19..20) {
        Some(".") => {
            let digits: String = text[20..].chars().take_while(char::is_ascii_digit).take(3).collect();
            format!("{digits:0<3}").parse::<i64>().ok()?
        }
        _ => 0,
    };
    Some(((days_from_civil(y, mo, d) * 24 + h) * 60 + mi) * 60_000 + s * 1000 + millis)
}

/// Days since 1970-01-01 (Howard Hinnant's algorithm).
fn days_from_civil(y: i64, m: i64, d: i64) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = y.div_euclid(400);
    let yoe = y - era * 400;
    let doy = (153 * (if m > 2 { m - 3 } else { m + 9 }) + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146_097 + doe - 719_468
}

/// The provider's display name. A derived id (`omp-frontend`) takes its
/// base's name; other unknown ids are shown as they are.
pub fn provider_label(id: &str) -> String {
    let known = [
        ("claude", "Claude Code"),
        ("codex", "Codex"),
        ("opencode", "OpenCode"),
        ("omp", "omp"),
        ("pi", "Pi"),
        ("gemini", "Gemini"),
        ("cursor", "Cursor"),
        ("copilot", "Copilot"),
    ];
    let base = |k: &str| id == k || id.strip_prefix(k).is_some_and(|rest| rest.starts_with('-'));
    match known.iter().find(|(k, _)| base(k)) {
        Some((_, label)) => (*label).to_owned(),
        None => id.to_owned(),
    }
}

/// The state bucket (Paseo's `deriveAgentStateBucket`) in Isla's words:
/// waiting, failed, running, done (finished, not yet seen) or idle.
pub fn state_of(agent: &Value) -> &'static str {
    let pending = agent.get("pendingPermissions").and_then(Value::as_array).map_or(0, Vec::len);
    let status = str_of(agent, "status").unwrap_or("idle");
    let reason = str_of(agent, "attentionReason");
    if pending > 0 || reason == Some("permission") {
        "waiting"
    } else if status == "error" || reason == Some("error") {
        "failed"
    } else if status == "running" || status == "initializing" {
        "running"
    } else if agent.get("requiresAttention").and_then(Value::as_bool) == Some(true) {
        "done"
    } else {
        "idle"
    }
}

fn basename(path: &str) -> &str {
    path.trim_end_matches('/').rsplit('/').next().unwrap_or(path)
}

/// The agent PROTOCOL.md describes, from a snapshot, its placement (or
/// null) and the live verb the helper keeps for it.
pub fn agent(raw: &Value, placement: &Value, verb: &str) -> Value {
    let provider = str_of(raw, "provider").unwrap_or("agent");
    let cwd = str_of(raw, "cwd").unwrap_or("");
    let workspace = str_of(placement, "workspaceName")
        .or_else(|| placement.get("checkout").and_then(|c| str_of(c, "branch")))
        .unwrap_or_else(|| basename(cwd));
    let project = str_of(placement, "projectName").unwrap_or("");
    let labels = raw.get("labels").cloned().unwrap_or(Value::Null);
    let turn = raw.get("activeTurn").cloned().unwrap_or(Value::Null);
    let prompts: Vec<Value> = raw
        .get("pendingPermissions")
        .and_then(Value::as_array)
        .map(|list| list.iter().map(|r| prompt::prompt(str_of(raw, "id").unwrap_or(""), r)).collect())
        .unwrap_or_default();
    json!({
        "id": str_of(raw, "id").unwrap_or(""),
        "title": str_of(raw, "title").unwrap_or("New agent"),
        "provider": provider,
        "providerLabel": provider_label(provider),
        "model": str_of(raw, "model").unwrap_or(""),
        "state": state_of(raw),
        "project": project,
        "workspace": workspace,
        "parentId": str_of(&labels, PARENT_LABEL).unwrap_or(""),
        "startedAt": ms_of(&turn, "startedAt"),
        "updatedAt": ms_of(raw, "updatedAt"),
        "verb": verb,
        "error": str_of(raw, "lastError").unwrap_or(""),
        "prompts": prompts,
    })
}
