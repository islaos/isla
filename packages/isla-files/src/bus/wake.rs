//! `isla-files wake NAME`: D-Bus activation through the running island,
//! which starts the core; then waits for the core to own NAME.

use std::time::{Duration, Instant};

use anyhow::{Context, Result, anyhow, bail};
use zbus::blocking::Connection;

/// `isla-files wake NAME`, the Exec of the D-Bus activation files: asks
/// the running island to start the core (which takes NAME), then waits for
/// NAME so the bus sees the activation succeed. The island is reached
/// with `qs -c isla` (plain `qs` when QS_CONFIG_PATH or QS_CONFIG_NAME
/// picks the config); `ISLA_QS`, a whitespace-separated command line like
/// isla-sandbox's `quickshell -p DIR`, replaces it.
pub fn wake(args: &[String]) -> Result<()> {
    let name = args.first().ok_or_else(|| anyhow!("usage: isla-files wake NAME"))?;
    let mut line = qs_line()?;
    let qs = line.remove(0);
    let status = std::process::Command::new(&qs)
        .args(&line)
        .args(["ipc", "call", "isla", "startFiles"])
        .status()
        .with_context(|| format!("running {qs}"))?;
    if !status.success() {
        bail!("{qs} ipc call isla startFiles: {status}");
    }
    wait_for_owner(name)
}

/// The command line that reaches the island, never empty.
fn qs_line() -> Result<Vec<String>> {
    let line: Vec<String> = match std::env::var("ISLA_QS") {
        Ok(custom) => custom.split_whitespace().map(str::to_owned).collect(),
        Err(_)
            if std::env::var_os("QS_CONFIG_PATH").is_some()
                || std::env::var_os("QS_CONFIG_NAME").is_some() =>
        {
            vec!["qs".into()]
        }
        Err(_) => vec!["qs".into(), "-c".into(), "isla".into()],
    };
    if line.is_empty() {
        bail!("ISLA_QS is empty");
    }
    Ok(line)
}

/// Waits up to 20 seconds for `name` to get an owner on the session bus.
fn wait_for_owner(name: &str) -> Result<()> {
    let conn = Connection::session().context("no session bus")?;
    let dbus = zbus::blocking::fdo::DBusProxy::new(&conn)?;
    let deadline = Instant::now() + Duration::from_secs(20);
    let bus_name = zbus::names::BusName::try_from(name)?;
    while Instant::now() < deadline {
        if dbus.name_has_owner(bus_name.clone())? {
            return Ok(());
        }
        std::thread::sleep(Duration::from_millis(100));
    }
    bail!("{name} did not appear")
}
