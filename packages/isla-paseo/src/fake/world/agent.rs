//! A fixture agent as the daemon's snapshot, and the daemon's time format.

use serde_json::{Value, json};

use crate::normalize::{PARENT_LABEL, str_of};

/// A fixture agent: its snapshot and its project placement.
#[derive(Clone)]
pub struct Agent {
    pub raw: Value,
    pub placement: Value,
    /// Hidden until a `spawn` step shows it.
    pub hidden: bool,
}

/// Unix ms as the daemon writes times (`toISOString`, UTC).
pub fn iso(ms: i64) -> String {
    let (days, rest) = (ms.div_euclid(86_400_000), ms.rem_euclid(86_400_000));
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = yoe + era * 400 + i64::from(m <= 2);
    let (h, mi, s, milli) = (rest / 3_600_000, rest / 60_000 % 60, rest / 1000 % 60, rest % 1000);
    format!("{y:04}-{m:02}-{d:02}T{h:02}:{mi:02}:{s:02}.{milli:03}Z")
}

/// A fixture entry (PROTOCOL.md, "Fake mode") as a daemon snapshot.
pub fn agent_from(def: &Value, now: i64) -> Agent {
    let running = str_of(def, "status") == Some("running");
    let since = def.get("since").and_then(Value::as_f64).unwrap_or(0.0);
    let started = now - (since * 1000.0) as i64;
    let mut labels = json!({});
    if let Some(parent) = str_of(def, "parent") {
        labels[PARENT_LABEL] = json!(parent);
    }
    let raw = json!({
        "id": str_of(def, "id").unwrap_or(""),
        "provider": str_of(def, "provider").unwrap_or("claude"),
        "cwd": format!("/home/demo/{}", str_of(def, "workspace").unwrap_or("main")),
        "model": str_of(def, "model").unwrap_or(""),
        "title": str_of(def, "title").unwrap_or("New agent"),
        "status": if running { "running" } else { "idle" },
        "activeTurn": if running { json!({ "turnId": "t0", "startedAt": iso(started) }) } else { Value::Null },
        "createdAt": iso(started),
        "updatedAt": iso(now),
        "pendingPermissions": [],
        "labels": labels,
        "requiresAttention": false,
        "attentionReason": null,
    });
    let placement = json!({
        "projectKey": str_of(def, "project").unwrap_or(""),
        "projectName": str_of(def, "project").unwrap_or(""),
        "workspaceName": str_of(def, "workspace").unwrap_or(""),
        "checkout": {},
    });
    Agent { raw, placement, hidden: def.get("hidden").and_then(Value::as_bool) == Some(true) }
}
