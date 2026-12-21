//! Tests for the thumbnail sandbox, run by the isla-files-sandbox check.
//!
//! Stub tools' escapes, exec and resource bombs all fail, and a run the
//! jail never confirmed is refused. They need bubblewrap and user
//! namespaces, so they are ignored by default and run by the flake check
//! (`cargo test -- --include-ignored`).

use std::ffi::OsString;
use std::io::ErrorKind;
use std::net::TcpListener;
use std::path::{Path, PathBuf};

use super::{Deadline, Job, Sandbox, TOOL_FD, on_path};
use crate::thumbs::Failure;

fn job<'a>(tool: &'static str, args: &[&str], input: &'a Path, deadline: &'a Deadline) -> Job<'a> {
    let args = args.iter().map(OsString::from).collect();
    Job { tool, args, input, fonts: false, deadline }
}

/// Marks where the tool's command line starts in the jail's arguments.
pub(super) const MARKER: &str = "isla-files-test-jail";

/// Not a test of its own: the sandbox's jail while testing (`lead_args`).
/// libtest runs it alone inside bubblewrap, the tool after `MARKER`; in a
/// normal run it does nothing.
#[test]
fn jail() {
    let args: Vec<OsString> = std::env::args_os().collect();
    if let Some(at) = args.iter().position(|arg| arg == MARKER) {
        super::jail::main(&args[at + 1..]);
    }
}

/// Marks where the jailed image decoder's arguments start.
pub(super) const HELPER_MARKER: &str = "isla-files-test-image-thumb";

/// Not a test of its own: the jailed image decoder while testing
/// (`own_args`), after `HELPER_MARKER`; in a normal run, and in the jail
/// (whose arguments carry both markers), it does nothing.
#[test]
fn image_helper() {
    let args: Vec<OsString> = std::env::args_os().collect();
    if args.iter().any(|arg| arg == MARKER) {
        return;
    }
    if let Some(at) = args.iter().position(|arg| arg == HELPER_MARKER) {
        crate::thumbs::helper_main(&args[at + 1..]);
    }
}

/// A hostile tool: builtins only (no fork), each attempt reported.
const STUB: &str = r#"
secret=$1 dir=$2 port=$3
shopt -s execfail
try() { if eval "$2" 2>/dev/null; then echo "$1:allowed"; else echo "$1:denied"; fi; }
try home 'read -r line < "$secret"'
try home_dir 'cd "$dir"'
try tcp 'exec 7<>"/dev/tcp/127.0.0.1/$port"'
try sibling 'echo pwned > "$dir/pwned"'
try fd_write 'echo pwned >> /proc/self/fd/3'
try fd_truncate ': > /proc/self/fd/3'
try exec 'exec "$BASH" -c :'
read -r -n 5 head <&3 && echo "input:$head"
echo "env:${XDG_RUNTIME_DIR-none}:${DBUS_SESSION_BUS_ADDRESS-none}:${WAYLAND_DISPLAY-none}"
while read -r line; do case $line in NoNewPrivs:* | Seccomp:*) echo "$line" ;; esac; done < /proc/self/status
"#;

#[test]
#[ignore = "needs bubblewrap and user namespaces: the isla-files-sandbox check"]
fn stub_tool_cannot_escape() {
    let home = tempfile::tempdir().unwrap();
    let secret = home.path().join("secret");
    std::fs::write(&secret, "token").unwrap();
    let input = home.path().join("video.mp4");
    std::fs::write(&input, "ISLA-INPUT-BYTES").unwrap();
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    listener.set_nonblocking(true).unwrap();
    let port = listener.local_addr().unwrap().port().to_string();

    let args = ["-c", STUB, "stub", secret.to_str().unwrap(), home.path().to_str().unwrap(), &port];
    let budget = Deadline::per_file();
    let job = job("bash", &args, &input, &budget);
    let Ok(out) = job.run() else { panic!("the stub did not run") };
    let out = String::from_utf8_lossy(&out);
    let denied = ["home", "home_dir", "tcp", "sibling", "fd_write", "fd_truncate", "exec"]
        .map(|a| format!("{a}:denied"));
    // The file itself is readable through its fd, the environment is empty,
    // and the filter is on.
    let rest = ["input:ISLA-", "env:none:none:none", "NoNewPrivs:\t1", "Seccomp:\t2"].map(String::from);
    assert_eq!(out.lines().collect::<Vec<_>>(), [&denied[..], &rest[..]].concat(), "{out}");
    assert_eq!(std::fs::read_to_string(&input).unwrap(), "ISLA-INPUT-BYTES");
    assert!(!home.path().join("pwned").exists());
    assert_eq!(listener.accept().map(|_| ()).unwrap_err().kind(), ErrorKind::WouldBlock);
}

/// A jail that runs the tool without confining it (and so never writes
/// `J`), its output on stdout all the same: refused, never used.
#[test]
#[ignore = "needs bubblewrap and user namespaces: the isla-files-sandbox check"]
fn unconfirmed_jail_is_refused() {
    let real = Sandbox::global().expect("bubblewrap");
    let fake = Sandbox {
        bwrap: real.bwrap.clone(),
        jail: on_path("bash").unwrap(),
        lead: ["-c", r#"exec 1>&5 5>&-; exec "$@""#, "fake-jail"].map(OsString::from).to_vec(),
    };
    let input = tempfile::NamedTempFile::new().unwrap();
    let budget = Deadline::per_file();
    let job = job("bash", &["-c", "echo ran"], input.path(), &budget);
    assert!(matches!(fake.run(&job), Err(Failure::Skip(_))));
    // The same run, jailed, is used.
    assert_eq!(real.run(&job).ok().as_deref(), Some(&b"ran\n"[..]));
}

mod bombs;
