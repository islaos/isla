//! The `tailscale` event from LocalAPI's Status and Prefs: the compact
//! shape the island shows (PROTOCOL.md, "Tailscale").

use serde_json::{Value, json};

const MAX_PEERS: usize = 100;
const MAX_NAME: usize = 64;
const MAX_OS: usize = 32;

/// The event's fields from `GET /status` and whether the helper's user is
/// tailscaled's operator.
pub fn build(status: &Value, operator: bool) -> Value {
    let me = &status["Self"];
    let mut peers: Vec<Peer> = match status["Peer"].as_object() {
        Some(map) => map.values().map(Peer::from).collect(),
        None => Vec::new(),
    };
    peers.sort_by(|a, b| {
        b.online.cmp(&a.online).then_with(|| a.key.cmp(&b.key)).then_with(|| a.id.cmp(&b.id))
    });
    let exit = peers.iter().find(|peer| peer.exit).map(|peer| json!({ "id": peer.id, "name": peer.name }));
    peers.truncate(MAX_PEERS);
    json!({
        "state": state(status["BackendState"].as_str().unwrap_or("")),
        "tailnet": status["CurrentTailnet"]["Name"].as_str().unwrap_or(""),
        "self": { "name": name(me), "ip": first_ip(me) },
        "operator": operator,
        "exitNode": exit,
        "peers": peers.iter().map(Peer::to_json).collect::<Vec<_>>(),
    })
}

/// The event while no daemon answers.
pub fn unavailable() -> Value {
    json!({ "state": "unavailable" })
}

/// Root, or Prefs.OperatorUser naming the helper's user.
pub fn is_operator(prefs: &Value, uid: u32, user: &str) -> bool {
    uid == 0 || (!user.is_empty() && prefs["OperatorUser"].as_str() == Some(user))
}

fn state(backend: &str) -> &'static str {
    match backend {
        "Running" => "running",
        "Stopped" => "stopped",
        "NeedsLogin" => "needsLogin",
        "NeedsMachineAuth" => "needsMachineAuth",
        "InUseOtherUser" => "otherUser",
        _ => "starting",
    }
}

struct Peer {
    id: String,
    name: String,
    /// The name folded for the case-insensitive sort.
    key: String,
    os: String,
    ip: String,
    online: bool,
    exit: bool,
    exit_option: bool,
}

impl Peer {
    fn from(peer: &Value) -> Peer {
        let name = name(peer);
        Peer {
            id: peer["ID"].as_str().unwrap_or("").to_string(),
            key: name.to_lowercase(),
            name,
            os: peer["OS"].as_str().unwrap_or("").chars().take(MAX_OS).collect(),
            ip: first_ip(peer),
            online: peer["Online"].as_bool().unwrap_or(false),
            exit: peer["ExitNode"].as_bool().unwrap_or(false),
            exit_option: peer["ExitNodeOption"].as_bool().unwrap_or(false),
        }
    }

    fn to_json(&self) -> Value {
        json!({
            "id": self.id, "name": self.name, "os": self.os, "ip": self.ip,
            "online": self.online, "exitNode": self.exit, "exitNodeOption": self.exit_option,
        })
    }
}

/// The first label of DNSName, else HostName; no control characters, at
/// most 64 characters.
fn name(node: &Value) -> String {
    let dns = node["DNSName"].as_str().unwrap_or("").trim_end_matches('.');
    let label = dns.split('.').next().unwrap_or("");
    let raw = if label.is_empty() { node["HostName"].as_str().unwrap_or("") } else { label };
    raw.chars().filter(|c| !c.is_control()).take(MAX_NAME).collect()
}

fn first_ip(node: &Value) -> String {
    node["TailscaleIPs"][0].as_str().unwrap_or("").to_string()
}

#[cfg(test)]
mod tests;
