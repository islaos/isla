//! Maps a Google API error answer (status and JSON body) to a PROTOCOL.md
//! error code, plus two internal ones: `gone` (410, a dropped sync token)
//! and `rateLimit` (429 or a 403 rate limit, retried with backoff).

use serde_json::Value;

use crate::proto::Failure;

/// 403 reasons that mean the Calendar API is off in GNOME's project.
const API_DISABLED: &[&str] = &["accessNotConfigured", "SERVICE_DISABLED"];
/// 403 reasons that mean the Workspace admin blocks the client.
const BLOCKED: &[&str] = &["admin_policy_enforced", "domainPolicy"];
/// 403 reasons that mean "too fast".
const RATE: &[&str] = &["rateLimitExceeded", "userRateLimitExceeded", "quotaExceeded", "RATE_LIMIT_EXCEEDED"];

pub fn classify(status: u16, body: &str) -> Failure {
    let (reason, message) = reason(body);
    let text = if reason.is_empty() {
        format!("{status} {message}")
    } else {
        format!("{reason}: {status} {message}")
    };
    let code = match status {
        400 => "invalid",
        401 => "reauth",
        403 => forbidden(&reason),
        404 => "notFound",
        409 | 412 => "conflict",
        410 => "gone",
        429 => "rateLimit",
        _ => "http",
    };
    Failure::new(code, text.trim_end())
}

fn forbidden(reason: &str) -> &'static str {
    if API_DISABLED.contains(&reason) {
        "apiDisabled"
    } else if BLOCKED.contains(&reason) {
        "blocked"
    } else if RATE.contains(&reason) {
        "rateLimit"
    } else {
        // `forbidden`, `forbiddenForNonOrganizer`, `requiredAccessLevel`: an
        // event or calendar this account may not change. The sync turns it
        // into `blocked` when the whole calendar list is refused.
        "readOnly"
    }
}

/// `(reason, message)`: `error.errors[0].reason`, else the `ErrorInfo`
/// detail's reason, else `error.status`; the message is `error.message`.
fn reason(body: &str) -> (String, String) {
    let Ok(json) = serde_json::from_str::<Value>(body) else {
        return (String::new(), body.chars().take(200).collect());
    };
    let error = &json["error"];
    if let Some(text) = error.as_str() {
        // OAuth endpoints answer {"error": "admin_policy_enforced", ...}.
        return (text.to_owned(), json["error_description"].as_str().unwrap_or_default().to_owned());
    }
    let message = error["message"].as_str().unwrap_or_default().to_owned();
    let from_errors = error["errors"][0]["reason"].as_str();
    let from_details = error["details"]
        .as_array()
        .and_then(|details| details.iter().find_map(|detail| detail["reason"].as_str()));
    let reason = from_errors.or(from_details).or(error["status"].as_str()).unwrap_or_default();
    (reason.to_owned(), message)
}
