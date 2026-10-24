//! Tailscale through tailscaled's LocalAPI on its Unix socket: the probe,
//! the watch that sends `tailscale` events, and the two prefs the island
//! sets. PROTOCOL.md, "Tailscale".

mod event;
mod http;
mod watch;

use std::ffi::{CStr, c_char};
use std::os::unix::fs::FileTypeExt;
use std::sync::Arc;

use serde_json::{Value, json};

use crate::proto::Req;
use crate::sandbox;

const DEFAULT_SOCKET: &str = "/var/run/tailscale/tailscaled.sock";
const STATUS: &str = "/localapi/v0/status";
const PREFS: &str = "/localapi/v0/prefs";
/// NotifyInitialState | NotifyNoPrivateKeys | NotifyRateLimit.
const WATCH: &str = "/localapi/v0/watch-ipn-bus?mask=274";

/// Who the helper runs as, for `operator`.
pub struct User {
    pub uid: u32,
    pub name: String,
}

pub struct Tailscale {
    /// None inside a sandbox without its own socket.
    socket: Option<Arc<str>>,
    watcher: watch::Watcher,
}

/// Resolves the socket (the sandbox fence) and who the user is; nothing
/// connects until a request.
pub fn start() -> Tailscale {
    let socket = sandbox::socket("ISLA_TAILSCALE_SOCKET", DEFAULT_SOCKET).map(Arc::from);
    // SAFETY: getuid has no preconditions.
    let uid = unsafe { libc::getuid() };
    let name = std::env::var("USER").ok().filter(|name| !name.is_empty()).or_else(|| passwd_name(uid));
    let user = User { uid, name: name.unwrap_or_default() };
    Tailscale { socket, watcher: watch::Watcher::new(Arc::new(user)) }
}

impl Tailscale {
    /// Handles the `tailscale*` commands; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        match req.cmd.as_str() {
            "tailscaleProbe" => req.ok(json!({ "present": self.present().is_some() })),
            "tailscaleWatch" => match self.present() {
                Some(socket) => {
                    self.watcher.watch(socket);
                    req.ok(json!({}));
                }
                None => req.fail("offline", "no tailscaled socket"),
            },
            "tailscaleUnwatch" => {
                self.watcher.unwatch();
                req.ok(json!({}));
            }
            "tailscaleSet" => self.set(req),
            _ => return Err(req),
        }
        Ok(())
    }

    /// The socket when its path is a socket now: a stat, no connection.
    fn present(&self) -> Option<&Arc<str>> {
        let socket = self.socket.as_ref()?;
        let meta = std::fs::metadata(&**socket).ok()?;
        meta.file_type().is_socket().then_some(socket)
    }

    /// `PATCH /prefs` on its own thread, so stdin never waits on tailscaled.
    fn set(&self, req: Req) {
        let body = match (req.get("running"), req.get("exitNode")) {
            (Some(Value::Bool(running)), None) => json!({ "WantRunning": running, "WantRunningSet": true }),
            (None, Some(Value::String(id))) => json!({
                "ExitNodeID": id, "ExitNodeIDSet": true, "ExitNodeIP": "", "ExitNodeIPSet": true,
            }),
            _ => return req.fail("invalid", "exactly one of running (a bool) or exitNode (a string)"),
        };
        let Some(socket) = self.socket.clone() else { return req.fail("offline", "no tailscaled socket") };
        std::thread::spawn(move || match http::request(&socket, "PATCH", PREFS, Some(&body.to_string())) {
            Ok(response) if response.status == 200 => req.ok(json!({})),
            Ok(response) if response.status == 403 => req.fail("denied", &response.first_line()),
            Ok(response) => {
                let message = format!("tailscaled answered {}: {}", response.status, response.first_line());
                req.fail("failed", &message);
            }
            Err(error @ http::Error::Connect(_)) => req.fail("offline", &error.to_string()),
            Err(error) => req.fail("failed", &error.to_string()),
        });
    }
}

/// The user's name from the password database, when `USER` is unset.
fn passwd_name(uid: u32) -> Option<String> {
    let mut pwd = std::mem::MaybeUninit::<libc::passwd>::uninit();
    let mut buf = vec![0 as c_char; 4096];
    let mut found: *mut libc::passwd = std::ptr::null_mut();
    // SAFETY: getpwuid_r fills `pwd` with strings in `buf`, both alive
    // while the name is copied out; `found` is null when there is none.
    unsafe {
        let code = libc::getpwuid_r(uid, pwd.as_mut_ptr(), buf.as_mut_ptr(), buf.len(), &mut found);
        if code != 0 || found.is_null() || (*found).pw_name.is_null() {
            return None;
        }
        Some(CStr::from_ptr((*found).pw_name).to_string_lossy().into_owned())
    }
}
