//! The requesting process as the kernel reports it: polkitd's
//! `polkit.subject-pid`, its executable (`/proc/<pid>/exe`) and its
//! ancestry (`/proc/<pid>/stat`), which the island matches to a window.
//!
//! polkitd 127 sends the agent only the subject's and the caller's pids in
//! the details (`polkit.subject-pid`, `polkit.caller-pid`): nothing else a
//! process could have chosen. A multi-call binary (coreutils, busybox) is
//! named by the program and, after it, the name it was run as (argv[0],
//! which the process chooses): "coreutils (as sleep)", never argv[0] alone.

use std::collections::HashMap;

/// How far up the ancestry goes.
const MAX_ANCESTRY: usize = 32;
/// Programs that act as whichever tool argv[0] names.
const MULTICALL: [&str; 4] = ["coreutils", "busybox", "toybox", "uutils"];

/// The requesting process, as far as it can be read.
#[derive(Debug, Default, PartialEq, Eq)]
pub struct Subject {
    pub pid: Option<u32>,
    /// The executable's full path; "" when it cannot be read (another
    /// user's process, or gone).
    pub program: String,
    /// The name the title uses (`label`).
    pub name: String,
    /// The subject and its parents, nearest first.
    pub ancestry: Vec<Ancestor>,
}

#[derive(Debug, PartialEq, Eq)]
pub struct Ancestor {
    pub pid: u32,
    /// `label`, "" when unreadable.
    pub name: String,
    /// The executable's full path, "" when unreadable.
    pub exe: String,
}

fn pid_in(details: &HashMap<String, String>, key: &str) -> Option<u32> {
    details.get(key).and_then(|p| p.parse::<u32>().ok()).filter(|p| *p > 1)
}

pub fn read(details: &HashMap<String, String>) -> Subject {
    let pid = pid_in(details, "polkit.subject-pid");
    let program = pid.and_then(executable).unwrap_or_default();
    let name = pid.map(|p| label(&program, &argv0(p))).unwrap_or_default();
    Subject { pid, program, name, ancestry: pid.map(ancestry).unwrap_or_default() }
}

/// The executable the kernel reports for `pid`.
fn executable(pid: u32) -> Option<String> {
    std::fs::read_link(format!("/proc/{pid}/exe")).ok().map(|p| p.to_string_lossy().into_owned())
}

fn argv0(pid: u32) -> String {
    let cmdline = std::fs::read(format!("/proc/{pid}/cmdline")).unwrap_or_default();
    let first = cmdline.split(|b| *b == 0).next().unwrap_or_default();
    String::from_utf8_lossy(first).into_owned()
}

/// A program's file name, without Nix's wrapper marks (`.ghostty-wrapped`
/// is ghostty).
pub fn short(path: &str) -> String {
    let base = path.rsplit('/').next().unwrap_or_default();
    let base = base.strip_suffix("-wrapped").unwrap_or(base);
    base.strip_prefix('.').filter(|b| !b.is_empty()).unwrap_or(base).to_owned()
}

/// The program's file name, and for a multi-call binary the tool argv[0]
/// names: "coreutils (as sleep)". "" without a program.
fn label(program: &str, argv0: &str) -> String {
    let name = short(program);
    let tool = short(argv0);
    if MULTICALL.contains(&name.as_str()) && !tool.is_empty() && tool != name {
        format!("{name} (as {tool})")
    } else {
        name
    }
}

/// `pid` and its parents up to (not including) init.
fn ancestry(pid: u32) -> Vec<Ancestor> {
    let mut out = Vec::new();
    let mut at = pid;
    while at > 1 && out.len() < MAX_ANCESTRY {
        let Ok(stat) = std::fs::read_to_string(format!("/proc/{at}/stat")) else { break };
        let Some(parent) = parent_in(&stat) else { break };
        let exe = executable(at).unwrap_or_default();
        out.push(Ancestor { pid: at, name: label(&exe, &argv0(at)), exe });
        at = parent;
    }
    out
}

/// The parent in `pid (comm) state ppid ...`: comm may hold spaces and
/// parentheses, so it ends at the last `)`.
fn parent_in(stat: &str) -> Option<u32> {
    let mut rest = stat.get(stat.rfind(')')? + 1..)?.split_whitespace();
    rest.next()?;
    rest.next()?.parse().ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_the_parent_past_awkward_names() {
        assert_eq!(parent_in("4821 (ghostty) S 1200 4821 ..."), Some(1200));
        assert_eq!(parent_in("77 (a (b) c) R 5 77"), Some(5));
        assert_eq!(parent_in("garbage"), None);
    }

    #[test]
    fn the_details_never_name_the_program() {
        let me = std::process::id();
        let details = HashMap::from([
            ("polkit.subject-pid".to_owned(), me.to_string()),
            ("program".to_owned(), "/run/current-system/sw/bin/systemctl".to_owned()),
            ("command_line".to_owned(), "/run/current-system/sw/bin/systemctl start x".to_owned()),
        ]);
        let subject = read(&details);
        let exe = executable(me).unwrap();
        assert_eq!(subject.program, exe, "the kernel's word, not the details'");
        assert_eq!(subject.pid, Some(me));
        assert_eq!(subject.ancestry.first().map(|a| (a.pid, a.exe.as_str())), Some((me, exe.as_str())));
    }

    #[test]
    fn init_and_garbage_are_no_subject() {
        for pid in ["1", "0", "-4", "x"] {
            let details = HashMap::from([("polkit.subject-pid".to_owned(), pid.to_owned())]);
            assert_eq!(read(&details), Subject::default(), "pid {pid}");
        }
    }

    #[test]
    fn names_programs_without_nix_wrappers() {
        assert_eq!(short("/nix/store/x-ghostty/bin/.ghostty-wrapped"), "ghostty");
        assert_eq!(short("/run/current-system/sw/bin/systemctl"), "systemctl");
        assert_eq!(short("/a/b c/my app"), "my app");
        assert_eq!(short(""), "");
    }

    #[test]
    fn a_multicall_binary_says_what_it_runs_as() {
        let coreutils = "/nix/store/abc-coreutils-9.5/bin/coreutils";
        assert_eq!(label(coreutils, "sleep"), "coreutils (as sleep)");
        assert_eq!(label(coreutils, "/run/current-system/sw/bin/rm"), "coreutils (as rm)");
        assert_eq!(label(coreutils, "coreutils"), "coreutils");
        assert_eq!(label(coreutils, ""), "coreutils");
        assert_eq!(label("/bin/busybox", "sh"), "busybox (as sh)");
        assert_eq!(label("/usr/bin/zsh", "systemctl"), "zsh", "argv[0] never renames a program");
        assert_eq!(label("", "systemctl"), "", "argv[0] alone is never a name");
    }
}
