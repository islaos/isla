//! `processTable`: the union of the heaviest programs by CPU, memory, GPU
//! and GPU memory.

use serde_json::{Value, json};

use super::super::round1;
use super::Procs;

const ROWS: usize = 30;

/// The processes of one name.
#[derive(Default)]
pub(super) struct Group {
    pub(super) ticks: u64,
    pub(super) rss: u64,
    pub(super) pids: u32,
    pub(super) gpu: GpuUse,
}

/// A process's or a group's use of the GPU: None where it has none.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct GpuUse {
    pub usage: Option<f64>,
    pub memory: Option<u64>,
}

impl GpuUse {
    pub(super) fn add(&mut self, other: GpuUse) {
        if let Some(usage) = other.usage {
            *self.usage.get_or_insert(0.0) += usage;
        }
        if let Some(memory) = other.memory {
            *self.memory.get_or_insert(0) += memory;
        }
    }
}

/// `ticks` as a percentage of the window's jiffies.
pub(super) fn share(ticks: u64, elapsed: u64) -> f64 {
    if elapsed == 0 { 0.0 } else { round1(ticks as f64 * 100.0 / elapsed as f64) }
}

type Row<'a> = (&'a str, &'a Group);

impl Procs {
    /// The `processTable` field of the last refresh.
    pub fn table(&self) -> Value {
        table(self.groups.iter().map(|(name, group)| (name.as_str(), group)).collect(), self.elapsed)
    }
}

fn table(mut rows: Vec<Row>, elapsed: u64) -> Value {
    rows.sort_by(|(a_name, a), (b_name, b)| {
        b.ticks.cmp(&a.ticks).then(b.rss.cmp(&a.rss)).then_with(|| a_name.cmp(b_name))
    });
    let rankings = [
        ranked(&rows, |_| Some(0)),
        ranked(&rows, |group| Some(group.rss)),
        ranked(&rows, |group| {
            group.gpu.usage.filter(|usage| *usage > 0.0).map(|usage| (usage * 10.0) as u64)
        }),
        ranked(&rows, |group| group.gpu.memory),
    ];
    let picked = union(&rankings, rows.len());
    let kept = rows.iter().zip(picked).filter(|(_, picked)| *picked);
    Value::Array(kept.map(|(row, _)| row_json(row, elapsed)).collect())
}

/// The rows that have a key, largest first; equal keys stay in CPU order.
fn ranked(rows: &[Row], key: impl Fn(&Group) -> Option<u64>) -> Vec<usize> {
    let mut found: Vec<(u64, usize)> =
        rows.iter().enumerate().filter_map(|(i, (_, group))| Some((key(group)?, i))).collect();
    found.sort_by(|a, b| b.0.cmp(&a.0).then(a.1.cmp(&b.1)));
    found.into_iter().map(|(_, i)| i).collect()
}

/// One from each ranking in turn until 30 are picked, so every order is
/// right at the top.
fn union(rankings: &[Vec<usize>], len: usize) -> Vec<bool> {
    let mut picked = vec![false; len];
    let mut count = 0;
    let turns = (0..len).flat_map(|place| rankings.iter().filter_map(move |ranking| ranking.get(place)));
    for &row in turns {
        if count == ROWS {
            break;
        }
        count += usize::from(!picked[row]);
        picked[row] = true;
    }
    picked
}

fn row_json((name, group): &Row, elapsed: u64) -> Value {
    json!({
        "name": name,
        "pids": group.pids,
        "cpu": share(group.ticks, elapsed),
        "memory": group.rss,
        "gpu": group.gpu.usage.map(|usage| round1(usage.min(100.0))),
        "gpuMemory": group.gpu.memory,
    })
}
