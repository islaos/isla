//! Answers and their outcomes: the `agent_permission_response` the island
//! asks for (built like the app's PermissionRequestCard and
//! QuestionFormCard do), and the `resolved` event for a request answered
//! anywhere.

use anyhow::Result;
use serde_json::{Map, Value, json};

use super::{Out, Tracker};
use crate::normalize::{prompt, str_of};
use crate::proto::Failure;

/// How a response ends a request: answered (a question), always (an
/// "Always ..." action), allowed or denied.
fn outcome(request: &Value, response: &Value) -> &'static str {
    let allow = str_of(response, "behavior") == Some("allow");
    if !allow {
        return "denied";
    }
    if str_of(request, "kind") == Some("question") {
        return "answered";
    }
    let chosen = str_of(response, "selectedActionId");
    let always = prompt::actions(request).iter().any(|a| {
        str_of(a, "id") == chosen
            && chosen.is_some()
            && str_of(a, "label").is_some_and(|l| l.starts_with("Always"))
    });
    if always { "always" } else { "allowed" }
}

/// The response for an action of the request (by id).
fn action_response(request: &Value, id: &str) -> Result<Value> {
    let actions = prompt::actions(request);
    let action = actions
        .iter()
        .find(|a| str_of(a, "id") == Some(id))
        .ok_or_else(|| Failure::new("invalid", format!("no action `{id}`")))?;
    Ok(if str_of(action, "behavior") == Some("allow") {
        json!({ "behavior": "allow", "selectedActionId": id })
    } else {
        json!({ "behavior": "deny", "selectedActionId": id, "message": "Denied by user" })
    })
}

/// A question's answers (keyed by each question's `header`), with the
/// request's own input kept.
fn answer_response(request: &Value, answers: &Map<String, Value>) -> Value {
    let mut input = request.get("input").and_then(Value::as_object).cloned().unwrap_or_default();
    input.insert("answers".into(), Value::Object(answers.clone()));
    json!({ "behavior": "allow", "updatedInput": input })
}

/// Dismissing a question: optional comments are sent empty, anything
/// else is denied.
fn dismiss_response(request: &Value) -> Value {
    let questions = prompt::questions(request);
    let empty = !questions.is_empty()
        && questions
            .iter()
            .all(|q| q["empty"].as_bool() == Some(true) && q["options"].as_array().is_none_or(Vec::is_empty));
    if empty {
        let answers: Map<String, Value> =
            questions.iter().map(|q| (q["header"].as_str().unwrap_or("").to_owned(), json!(""))).collect();
        return answer_response(request, &answers);
    }
    json!({ "behavior": "deny", "message": "Dismissed by user" })
}

impl Tracker {
    fn request(&self, agent_id: &str, request_id: &str) -> Option<Value> {
        let raw = &self.agents.get(agent_id)?.raw;
        raw.get("pendingPermissions")?
            .as_array()?
            .iter()
            .find(|r| str_of(r, "id") == Some(request_id))
            .cloned()
    }

    /// `respond` (PROTOCOL.md): the daemon message answering one request
    /// with `actionId`, `answers` or `dismiss`. Nothing is recorded until
    /// the caller sent it (`sent`).
    pub fn respond(&self, args: &Map<String, Value>) -> Result<Value> {
        let field = |key: &str| args.get(key).and_then(Value::as_str).unwrap_or("");
        let (agent_id, request_id) = (field("agentId"), field("requestId"));
        let request = self
            .request(agent_id, request_id)
            .ok_or_else(|| Failure::new("notFound", format!("no pending request `{request_id}`")))?;
        let response = if let Some(answers) = args.get("answers").and_then(Value::as_object) {
            answer_response(&request, answers)
        } else if args.get("dismiss").and_then(Value::as_bool) == Some(true) {
            dismiss_response(&request)
        } else if let Some(id) = args.get("actionId").and_then(Value::as_str) {
            action_response(&request, id)?
        } else {
            return Err(Failure::new("invalid", "needs actionId, answers or dismiss").into());
        };
        Ok(json!({
            "type": "agent_permission_response",
            "agentId": agent_id,
            "requestId": request_id,
            "response": response,
        }))
    }

    /// The message went out: its request's resolution is the island's.
    pub fn sent(&mut self, message: &Value) {
        let field = |key: &str| message.get(key).and_then(Value::as_str).unwrap_or("");
        let (agent_id, request_id) = (field("agentId"), field("requestId"));
        if let Some(request) = self.request(agent_id, request_id) {
            let response = message.get("response").cloned().unwrap_or(Value::Null);
            self.mine.insert(request_id.to_owned(), outcome(&request, &response));
        }
    }

    /// The daemon resolved a request (an answer from the island, the
    /// Paseo window, or the agent itself moving on).
    pub(super) fn resolved(&mut self, payload: &Value) -> Out {
        let agent_id = str_of(payload, "agentId").unwrap_or("").to_owned();
        let request_id = str_of(payload, "requestId").unwrap_or("").to_owned();
        let resolution = payload.get("resolution").cloned().unwrap_or(Value::Null);
        let request = self.request(&agent_id, &request_id).or_else(|| self.known.remove(&request_id));
        let was_pending = self.vanished.remove(&request_id).is_some() || request.is_some();
        if !was_pending {
            return Vec::new();
        }
        let outcome = request.as_ref().map_or("gone", |r| outcome(r, &resolution));
        let by = if self.mine.remove(&request_id).is_some() { "isla" } else { "paseo" };
        let mut out = Vec::new();
        if let Some(entry) = self.agents.get_mut(&agent_id)
            && let Some(list) = entry.raw.get_mut("pendingPermissions").and_then(Value::as_array_mut)
            && list.iter().any(|r| str_of(r, "id") == Some(&request_id))
        {
            list.retain(|r| str_of(r, "id") != Some(&request_id));
            out.extend(self.agent_out(&agent_id));
        }
        self.known.remove(&request_id);
        let fields = json!({ "agentId": agent_id, "requestId": request_id, "outcome": outcome, "by": by });
        out.push(("resolved", fields));
        out
    }
}
