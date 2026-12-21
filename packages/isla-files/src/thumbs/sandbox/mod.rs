//! The sandbox the thumbnail tools (ffmpeg, ffprobe, pdftoppm and the image
//! decoder, this binary's `image-thumb` mode) run in.
//!
//! The video wallpapers' player's profile (PROTOCOL.md, "Thumbnails").
//!
//! bubblewrap, in a systemd user scope with the player's caps when there is
//! a user manager, gives the tool no home, no `/run/user`, no network, no
//! Wayland or D-Bus: only the Nix store, a private `/dev` and `/proc`, and
//! the file as an inherited read-only fd (`INPUT_FD`). Inside, the jail
//! (`isla-files jail`, this binary again) applies a Landlock ruleset (no
//! writes but to device nodes, no exec but of the tool and its ELF
//! interpreter), resource limits and a seccomp filter, then execs the tool.
//! It fails closed: without bubblewrap, user namespaces or Landlock ABI 3
//! there is no thumbnail, never an unsandboxed run.

mod elf;
mod input;
mod jail;
mod landlock;
mod run;
mod scope;
mod seccomp;

#[cfg(test)]
mod tests;

use std::ffi::OsString;
use std::path::{Path, PathBuf};
use std::sync::LazyLock;

pub use jail::main as jail_main;
pub(super) use run::{Deadline, Job};

/// The `Job::tool` that is this binary (the image decoder), not a store tool.
pub(super) const OWN_TOOL: &str = "isla-files";

/// The file the tool reads, inside the sandbox: its fd, and that fd as
/// ffmpeg's `-fd` argument and as a path for tools that want one.
pub(super) const INPUT_FD: i32 = 3;
pub(super) const INPUT_FD_ARG: &str = "3";
pub(super) const INPUT_PATH: &str = "/proc/self/fd/3";
/// The jail writes `J` here once it is applied, `E` when the exec failed.
const STATUS_FD: i32 = 4;
/// The tool's stdout, which the jail moves to fd 1 just before the exec:
/// bubblewrap's own stdout (and the test jail's, libtest) is /dev/null.
const OUTPUT_FD: i32 = 5;
/// The tool, opened by the jail, which execs it through this fd.
const TOOL_FD: i32 = 6;
/// Where the jail's binary is bound inside the sandbox.
const JAIL_PATH: &str = "/jail";

/// How to start the jail: bubblewrap, and the binary bwrap runs (with its
/// leading arguments) before the tool's command line.
pub(super) struct Sandbox {
    bwrap: PathBuf,
    jail: PathBuf,
    lead: Vec<OsString>,
}

impl Sandbox {
    /// The process' sandbox: bubblewrap from `ISLA_BWRAP` or `PATH`, and this
    /// binary as the jail. An error when either is missing.
    pub(super) fn global() -> Result<&'static Sandbox, &'static str> {
        static SANDBOX: LazyLock<Result<Sandbox, &'static str>> = LazyLock::new(Sandbox::from_env);
        SANDBOX.as_ref().map_err(|why| *why)
    }

    fn from_env() -> Result<Sandbox, &'static str> {
        let bwrap = std::env::var_os("ISLA_BWRAP")
            .map(PathBuf::from)
            .filter(|p| p.is_file())
            .or_else(|| on_path("bwrap"))
            .ok_or("bubblewrap is not installed")?;
        let jail = std::env::current_exe()
            .and_then(std::fs::canonicalize)
            .map_err(|_| "cannot find the isla-files binary")?;
        Ok(Sandbox { bwrap, jail, lead: lead_args() })
    }

    /// bubblewrap's arguments for `tool` (a store path) and its `args`.
    fn argv(&self, tool: &Path, args: &[OsString], fonts: Option<&Path>) -> Vec<OsString> {
        let mut a: Vec<OsString> = [
            "--unshare-all",
            "--die-with-parent",
            "--new-session",
            "--cap-drop",
            "ALL",
            "--clearenv",
            "--ro-bind",
            "/nix/store",
            "/nix/store",
            "--dev",
            "/dev",
            "--proc",
            "/proc",
            "--chdir",
            "/",
        ]
        .map(OsString::from)
        .to_vec();
        if let Some(fonts) = fonts {
            a.extend(["--ro-bind".into(), fonts.into(), "/etc/fonts".into()]);
        }
        a.extend([
            "--ro-bind".into(),
            self.jail.clone().into(),
            JAIL_PATH.into(),
            "--".into(),
            JAIL_PATH.into(),
        ]);
        a.extend(self.lead.iter().cloned());
        a.push(tool.into());
        a.extend(args.iter().cloned());
        a
    }
}

/// `isla-files jail TOOL ARGS...`.
#[cfg(not(test))]
fn lead_args() -> Vec<OsString> {
    vec!["jail".into()]
}

/// The test binary is the jail in tests: libtest runs only `tests::jail`,
/// which finds the tool's command line after the marker.
#[cfg(test)]
fn lead_args() -> Vec<OsString> {
    ["--exact", "-q", "--test-threads=1", "--", "thumbs::sandbox::tests::jail", tests::MARKER]
        .map(OsString::from)
        .to_vec()
}

/// The arguments of the jailed image decoder, whose tool is this binary at
/// `JAIL_PATH`: `isla-files image-thumb PX`.
#[cfg(not(test))]
pub(super) fn own_args(px: u32) -> Vec<OsString> {
    vec!["image-thumb".into(), px.to_string().into()]
}

/// In tests the binary is libtest, which runs only `tests::image_helper`.
#[cfg(test)]
pub(super) fn own_args(px: u32) -> Vec<OsString> {
    let name = "thumbs::sandbox::tests::image_helper";
    let list = ["--exact", "--nocapture", "--test-threads=1", "--", name, tests::HELPER_MARKER];
    list.map(OsString::from).into_iter().chain([px.to_string().into()]).collect()
}

/// `name` on `PATH`, resolved.
fn on_path(name: &str) -> Option<PathBuf> {
    let path = std::env::var_os("PATH")?;
    std::env::split_paths(&path)
        .map(|dir| dir.join(name))
        .find(|p| p.is_file())
        .and_then(|p| p.canonicalize().ok())
}

/// `name` on `PATH` if it resolves into the Nix store, the only place the
/// sandbox can run it from (with its libraries).
fn store_tool(name: &str) -> Result<PathBuf, String> {
    let tool = on_path(name).ok_or_else(|| format!("{name} is not installed"))?;
    if tool.starts_with("/nix/store/") {
        Ok(tool)
    } else {
        Err(format!("{name} is outside the Nix store, where the sandbox runs tools from"))
    }
}

/// The system's fontconfig directory when it lives in the Nix store
/// (NixOS), for pdftoppm's fonts; the fonts themselves are in the store.
fn fonts_dir() -> Option<PathBuf> {
    std::fs::canonicalize("/etc/fonts").ok().filter(|p| p.starts_with("/nix/store/"))
}
