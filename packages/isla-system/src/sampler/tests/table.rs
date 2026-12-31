//! `processTable`: the join by pid, the union of the four orders and the
//! null rules, on the real pass and in fake mode.

use std::time::Instant;

use serde_json::{Value, json};

use super::super::procs::{GpuUse, Procs};
use super::procs::{line, page, refresh};
use super::worker::{fake, ms, watch};

fn row<'a>(table: &'a Value, name: &str) -> &'a Value {
    table.as_array().unwrap().iter().find(|row| row["name"] == name).unwrap_or(&Value::Null)
}

fn gpu(usage: f64, memory: u64) -> GpuUse {
    GpuUse { usage: Some(usage), memory: Some(memory) }
}

#[test]
fn gpu_numbers_join_by_pid_and_add_up_by_name() {
    let mut procs = Procs::default();
    let lines =
        [(1, line(1, "chrome", 0, 0, 1)), (2, line(2, "chrome", 0, 0, 2)), (3, line(3, "zed", 0, 0, 1))];
    refresh(&mut procs, 1000, &lines);
    procs.used = [(1, gpu(10.0, 100)), (2, gpu(5.5, 50)), (99, gpu(9.0, 9))].into();
    refresh(&mut procs, 2000, &lines);
    let table = procs.table();
    assert_eq!(table.as_array().unwrap().len(), 2);
    let chrome = json!({ "name": "chrome", "pids": 2, "cpu": 0.0, "memory": 3 * page(), "gpu": 15.5, "gpuMemory": 150 });
    assert_eq!(*row(&table, "chrome"), chrome);
    assert_eq!(row(&table, "zed")["gpu"], Value::Null);
    assert_eq!(row(&table, "zed")["gpuMemory"], Value::Null);
}

#[test]
fn the_thirty_keep_the_top_of_every_order() {
    let mut procs = Procs::default();
    // 40 busy programs, and three idle and small ones: big in memory, on
    // the GPU, and in GPU memory.
    let lines = |busy: u64| -> Vec<(u32, String)> {
        let many = (1..=40).map(|pid| (pid, line(pid, &format!("p{pid}"), 0, busy * u64::from(pid), 10)));
        let odd = [(50, "ram", 9000), (51, "shader", 1), (52, "vram", 1)];
        many.chain(odd.map(|(pid, name, rss)| (pid, line(pid, name, 0, 0, rss)))).collect()
    };
    refresh(&mut procs, 1000, &lines(1));
    procs.used = [(51, gpu(80.0, 1)), (52, gpu(0.0, 1 << 30))].into();
    refresh(&mut procs, 100_000, &lines(2));
    let table = procs.table();
    assert_eq!(table.as_array().unwrap().len(), 30);
    for name in ["p40", "ram", "shader", "vram"] {
        assert!(row(&table, name).is_object(), "{name}");
    }
    assert_eq!(table[0]["name"], json!("p40"));
}

#[test]
fn fake_mode_has_the_table_and_the_fans() {
    let sample = |shown: bool| {
        let mut worker = fake(shown);
        let t0 = Instant::now();
        worker.watch(watch(&["processTable", "sensors", "gpu"], 1000), t0);
        worker.tick(t0 + ms(1500))
    };
    let shown = sample(true);
    assert!(shown.get("processes").is_none());
    assert_eq!(shown["processTable"].as_array().unwrap().len(), 12);
    assert_eq!(shown["fans"].as_array().unwrap().len(), 2);
    assert!(row(&shown["processTable"], "blender")["gpu"].is_number());
    assert_eq!(row(&shown["processTable"], "rustc")["gpu"], Value::Null);
    assert_eq!(shown["gpu"]["powerLimit"], json!(200.0));
    assert!(shown["gpu"]["clock"].is_u64() && shown["gpu"]["fan"].is_u64());
    let hidden = sample(false);
    assert_eq!(hidden["gpu"], Value::Null);
    let rows = hidden["processTable"].as_array().unwrap();
    assert!(rows.iter().all(|row| row["gpu"].is_null() && row["gpuMemory"].is_null()));
}
