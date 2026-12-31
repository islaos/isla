//! Tests of the sampler: the parsers on fixtures copied from a real host,
//! the delta math, process grouping, the network and disk rules, the EMA,
//! watch parsing and scheduling, and fake mode.

mod fake;
mod parsers;
mod procs;
mod rules;
mod table;
mod worker;

const STAT: &str = include_str!("fixtures/stat");
const MEMINFO: &str = include_str!("fixtures/meminfo");
const NET_DEV: &str = include_str!("fixtures/net_dev");
const MOUNTINFO: &str = include_str!("fixtures/mountinfo");
const LOADAVG: &str = include_str!("fixtures/loadavg");
const UPTIME: &str = include_str!("fixtures/uptime");
const PID_STAT: &str = include_str!("fixtures/pid_stat");
