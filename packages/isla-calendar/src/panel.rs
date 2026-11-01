//! `openPanel`: GNOME's Online Accounts panel, detached, optionally on one
//! account. The panel only runs under `XDG_CURRENT_DESKTOP=GNOME`.

use std::process::{Command, Stdio};

use serde_json::{Value, json};

use crate::proto::{Handled, Req};

pub fn handle(req: Req) -> Handled {
    if req.cmd != "openPanel" {
        return Err(req);
    }
    let account = req.get("account").and_then(Value::as_str).map(str::to_owned);
    let mut command = Command::new("setsid");
    command.args(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center", "online-accounts"]);
    command.args(account);
    // The panel is an app: not the island's GPU pins (shell/services/core/AppLaunch.qml).
    command.env_remove("__EGL_VENDOR_LIBRARY_FILENAMES").env_remove("VK_DRIVER_FILES");
    // stdout is the protocol: the panel never writes there.
    command.stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null());
    match command.spawn() {
        Ok(mut child) => {
            // Reaped in the background, so it never lingers as a zombie.
            std::thread::spawn(move || child.wait());
            req.ok(json!({}));
        }
        Err(error) => req.fail("http", format!("gnome-control-center: {error}")),
    }
    Ok(())
}
