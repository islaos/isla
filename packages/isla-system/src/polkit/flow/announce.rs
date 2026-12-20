//! The `polkitRequest` event.

use serde_json::{Value, json};

use super::Request;
use crate::polkit::subject::process;
use crate::polkit::{subject, words};
use crate::proto;

/// The `polkitRequest` event. Of polkitd's details only the subject's pid
/// is used, and the program comes from the kernel (process.rs).
pub(super) fn announce(request: &Request, first: u32) {
    let who = process::read(&request.details);
    let ancestry: Vec<Value> = who
        .ancestry
        .iter()
        .map(|a| json!({ "pid": a.pid, "name": words::plain(&a.name, 96), "exe": words::plain(&a.exe, 512) }))
        .collect();
    proto::event(
        "polkitRequest",
        json!({
            "request": request.id,
            "action": words::plain(&request.action, 256),
            "message": words::plain(&request.message, 300),
            "icon": words::plain(&request.icon, 128),
            "name": words::plain(&who.name, 96),
            "wants": words::what(&request.message),
            "program": words::plain(words::store_path(&who.program), 512),
            "pid": who.pid,
            "ancestry": ancestry,
            "identities": subject::describe(&request.users),
            "identity": first,
        }),
    );
}
