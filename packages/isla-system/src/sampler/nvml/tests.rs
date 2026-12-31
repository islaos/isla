//! The struct layouts, the two call protocol and the join by pid.

use std::cell::Cell;

use super::super::procs::GpuUse;
use super::apps::{ProcessInfo, Sample, fill, join};

fn info(pid: u32, used_memory: u64) -> ProcessInfo {
    ProcessInfo { pid, used_memory, ..ProcessInfo::default() }
}

fn sample(pid: u32, sm: u32) -> Sample {
    Sample { pid, sm, time_stamp: 1, ..Sample::default() }
}

fn used(usage: Option<f64>, memory: Option<u64>) -> GpuUse {
    GpuUse { usage, memory }
}

#[test]
fn the_structs_have_nvml_h_sizes() {
    assert_eq!(size_of::<ProcessInfo>(), 24);
    assert_eq!(size_of::<Sample>(), 32);
}

#[test]
fn a_pid_counts_once_and_its_samples_are_averaged() {
    let infos = [info(1, 100), info(1, 100), info(2, 50), info(3, u64::MAX)];
    let samples = [sample(1, 20), sample(1, 40), sample(4, 7)];
    let joined = join(&infos, Some(&samples));
    assert_eq!(joined[&1], used(Some(30.0), Some(100)));
    assert_eq!(joined[&2], used(Some(0.0), Some(50)));
    assert_eq!(joined[&3], used(Some(0.0), None));
    assert_eq!(joined[&4], used(Some(7.0), None));
    assert_eq!(join(&infos, None)[&1], used(None, Some(100)));
}

#[test]
fn the_buffer_is_sized_by_a_first_call() {
    let calls = Cell::new(0);
    let entries = fill::<u32>(|out, count| {
        calls.set(calls.get() + 1);
        if out.is_null() {
            *count = 2;
            return 7;
        }
        // SAFETY: the buffer holds at least the two entries asked for.
        unsafe { std::slice::from_raw_parts_mut(out, 2).copy_from_slice(&[5, 6]) };
        *count = 2;
        0
    });
    assert_eq!((entries, calls.get()), (Some(vec![5, 6]), 2));
    assert_eq!(fill::<u32>(|_, _| 0), Some(vec![]));
    assert_eq!(fill::<u32>(|_, _| 6), Some(vec![]));
    assert_eq!(fill::<u32>(|_, _| 3), None);
}
