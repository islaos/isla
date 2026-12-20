//! Parsing one `/proc/<pid>/stat` line and cleaning process names.

/// PF_KTHREAD in the `flags` field.
const KTHREAD: u64 = 0x0020_0000;
const WRAPPED: &str = "-wrapped";
/// TASK_COMM_LEN minus its terminator: the kernel cuts longer names.
const COMM_LEN: usize = 15;

/// The fields of one `/proc/<pid>/stat` line the glance needs.
#[derive(Debug, PartialEq, Eq)]
pub struct Stat<'a> {
    pub comm: &'a str,
    pub kthread: bool,
    /// utime + stime, in jiffies.
    pub ticks: u64,
    /// When it started, in jiffies after boot: with the pid, the process.
    pub start: u64,
    /// Resident pages.
    pub rss: u64,
}

/// `comm` sits between the first `(` and the last `)`, and may hold either.
pub fn parse_stat(line: &str) -> Option<Stat<'_>> {
    let open = line.find('(')?;
    let close = line.rfind(')')?;
    let comm = line.get(open + 1..close)?;
    // Fields from the third (`state`) on: flags is the 9th, utime and
    // stime the 14th and 15th, starttime the 22nd, rss the 24th.
    let mut fields = line.get(close + 1..)?.split_ascii_whitespace().map(|v| v.parse::<u64>().ok());
    let flags = fields.nth(6)??;
    let ticks = fields.nth(4)?? + fields.next()??;
    let start = fields.nth(6)??;
    let rss = fields.nth(1)??;
    Some(Stat { comm, kthread: flags & KTHREAD != 0, ticks, start, rss })
}

/// A leading `.` and a trailing `-wrapped` dropped (NixOS wrappers), the
/// latter also when the kernel cut it (`-wrappe`, `-wrapp`, ... ending a
/// 15 character comm).
pub fn clean_name(comm: &str) -> &str {
    let name = comm.strip_prefix('.').unwrap_or(comm);
    let cut = if let Some(stripped) = name.strip_suffix(WRAPPED) {
        stripped
    } else if comm.len() == COMM_LEN {
        (1..WRAPPED.len()).rev().find_map(|n| name.strip_suffix(&WRAPPED[..n])).unwrap_or(name)
    } else {
        name
    };
    if cut.is_empty() { comm } else { cut }
}
