//! `send` filed in Sent in the source's thread, and `attachment` saved
//! like the real one.

use std::path::PathBuf;

use serde_json::json;

use crate::fake::state::{Mail, State};
use crate::fake::{Out, Reply};
use crate::files;
use crate::mime::compose::{self, Draft};
use crate::model::Person;
use crate::proto::{Req, fail};

pub fn send(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    let me = s.usable(&account)?.email.clone();
    let draft = Draft {
        mode: req.str("mode")?,
        to: compose::people(req.get("to"))?,
        cc: compose::people(req.get("cc"))?,
        bcc: compose::people(req.get("bcc"))?,
        subject: req.text("subject"),
        text: req.text("text"),
    };
    if !matches!(draft.mode.as_str(), "reply" | "replyAll" | "forward") {
        return fail("invalid", format!("unknown mode `{}`", draft.mode));
    }
    let source_id = req.str("source")?;
    let Some(source) = s.mails.iter().find(|m| m.account == account && m.id == source_id).cloned() else {
        return fail("notFound", format!("no message `{source_id}`"));
    };
    let parsed = source.parsed(false);
    // Built like a real send, so a bad recipient fails the same way.
    compose::build(&draft, &Person::new("", &me), &parsed)?;
    let subject = compose::subject(&draft, &parsed);
    let uid = s.next_uid();
    let files = if draft.forward() {
        source.files.iter().filter(|f| !f.inline).cloned().collect()
    } else {
        Vec::new()
    };
    s.mails.push(Mail {
        uid,
        id: State::new_id(uid),
        account: account.clone(),
        from: Person::new("", &me),
        to: draft.to.clone(),
        cc: draft.cc.clone(),
        date: crate::now_ms(),
        text: compose::body(&draft, &parsed),
        labels: vec!["sent".into()],
        thread: source.thread.clone(),
        subject,
        files,
        ..Mail::default()
    });
    Ok(Out::new(json!({})).event("changed", json!({ "account": account, "boxes": ["sent", "all"] })))
}

pub fn attachment(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    s.usable(&account)?;
    let id = req.str("message")?;
    let index = req.u64("index", u64::MAX) as usize;
    let Some(mail) = s.mails.iter().find(|m| m.account == account && m.id == id) else {
        return fail("notFound", format!("no message `{id}`"));
    };
    let Some(file) = mail.files.get(index) else {
        return fail("notFound", format!("no attachment {index}"));
    };
    let dir = match req.get("dir").and_then(|d| d.as_str()) {
        Some(dir) if !dir.is_empty() => PathBuf::from(dir),
        // Never the real Downloads: fake mode runs in tests.
        _ => std::env::var_os("ISLA_MAIL_DOWNLOADS")
            .map_or_else(|| std::env::temp_dir().join("isla-mail-downloads"), PathBuf::from),
    };
    let path = files::save(&dir, &file.name, &Mail::bytes(file))?;
    Ok(Out::new(json!({ "path": path })))
}
