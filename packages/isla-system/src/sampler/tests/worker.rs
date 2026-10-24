//! Watch parsing, the schedule, and fake mode's samples.

use std::time::{Duration, Instant};

use serde_json::{Value, json};

use super::super::fake::GPU_NAME;
use super::super::{Config, Kinds, Watch, Worker, parse_watch};
use crate::proto::Req;

const ALL: [&str; 8] = ["cpu", "memory", "disks", "network", "gpu", "sensors", "load", "processes"];

fn ms(n: u64) -> Duration {
    Duration::from_millis(n)
}

fn watch(kinds: &[&str], interval: u64) -> Watch {
    let line = json!({ "id": 1, "cmd": "watch", "kinds": kinds, "interval": interval }).to_string();
    parse_watch(&Req::parse(&line).unwrap()).unwrap()
}

fn parsed(fields: &str) -> Result<Watch, &'static str> {
    parse_watch(&Req::parse(&format!(r#"{{"id":1,"cmd":"watch"{fields}}}"#)).unwrap())
}

fn fake(gpu: bool) -> Worker {
    Worker::new(Config { fake: true, gpu })
}

#[test]
fn the_interval_is_clamped_and_defaults_to_two_seconds() {
    let interval = |fields: &str| parsed(fields).unwrap().interval;
    assert_eq!(interval(r#","kinds":["cpu"]"#), ms(2000));
    assert_eq!(interval(r#","kinds":["cpu"],"interval":null"#), ms(2000));
    assert_eq!(interval(r#","kinds":["cpu"],"interval":100"#), ms(500));
    assert_eq!(interval(r#","kinds":["cpu"],"interval":-5"#), ms(500));
    assert_eq!(interval(r#","kinds":["cpu"],"interval":60000"#), ms(10_000));
    assert_eq!(interval(r#","kinds":["cpu"],"interval":1500.7"#), ms(1500));
    assert!(parsed(r#","kinds":["cpu"],"interval":"1000""#).is_err());
}

#[test]
fn kinds_must_be_a_non_empty_list_of_known_names() {
    let kinds = parsed(r#","kinds":["cpu","load","cpu"]"#).unwrap().kinds;
    assert_eq!(kinds, Kinds::CPU.with(Kinds::LOAD));
    for bad in [r#","kinds":[]"#, r#","kinds":"cpu""#, r#","kinds":["cpu","fans"]"#, r#","kinds":[1]"#, ""] {
        assert!(parsed(bad).is_err(), "{bad}");
    }
    assert_eq!(watch(&ALL, 1000).kinds, Kinds(255));
}

#[test]
fn a_watch_from_idle_samples_after_half_a_second_then_every_interval() {
    let mut worker = fake(true);
    let t0 = Instant::now();
    let reply = worker.watch(watch(&["cpu"], 1000), t0);
    assert_eq!(reply, json!({ "gpu": false, "gpuName": "", "cores": 20 }));
    assert_eq!(worker.next(), Some(t0 + ms(500)));
    worker.tick(t0 + ms(503));
    assert_eq!(worker.next(), Some(t0 + ms(1500)));
    // Only the interval grows: the schedule keeps running.
    worker.watch(watch(&["cpu"], 2000), t0 + ms(900));
    assert_eq!(worker.next(), Some(t0 + ms(1500)));
    worker.tick(t0 + ms(1500));
    assert_eq!(worker.next(), Some(t0 + ms(3500)));
    // A kind added reports 500 ms after its baseline, not on the old
    // deadline (a rate over a few ms would be a spike).
    worker.watch(watch(&["cpu", "memory"], 2000), t0 + ms(1600));
    assert_eq!(worker.next(), Some(t0 + ms(2100)));
    worker.tick(t0 + ms(2100));
    assert_eq!(worker.next(), Some(t0 + ms(4100)));
    // A shorter interval takes effect at once.
    worker.watch(watch(&["cpu", "memory"], 500), t0 + ms(2200));
    assert_eq!(worker.next(), Some(t0 + ms(2700)));
    // Stalled past a deadline: the missed ticks are skipped.
    worker.tick(t0 + ms(9000));
    assert_eq!(worker.next(), Some(t0 + ms(9500)));
    worker.unwatch();
    assert_eq!(worker.next(), None);
    assert_eq!(worker.tick(t0 + ms(11_000)), Value::Null);
}

#[test]
fn processes_come_a_second_after_their_baseline_then_every_two() {
    let mut worker = fake(true);
    let t0 = Instant::now();
    worker.watch(watch(&["processes"], 1000), t0);
    let has = |sample: Value| sample.get("processes").is_some();
    assert!(!has(worker.tick(t0 + ms(500))));
    assert!(has(worker.tick(t0 + ms(1500))));
    assert!(!has(worker.tick(t0 + ms(2500))));
    assert!(has(worker.tick(t0 + ms(3500))));
}

#[test]
fn a_kind_added_to_a_running_watch_takes_its_baseline_then() {
    let mut worker = fake(true);
    let t0 = Instant::now();
    worker.watch(watch(&["cpu"], 1000), t0);
    worker.tick(t0 + ms(500));
    worker.watch(watch(&["cpu", "processes"], 1000), t0 + ms(3000));
    assert!(worker.tick(t0 + ms(3500)).get("processes").is_none());
    assert!(worker.tick(t0 + ms(4500)).get("processes").is_some());
}

#[test]
fn fake_mode_answers_every_kind() {
    let mut worker = fake(true);
    let t0 = Instant::now();
    let reply = worker.watch(watch(&ALL, 1000), t0);
    assert_eq!(reply, json!({ "gpu": true, "gpuName": GPU_NAME, "cores": 20 }));
    worker.tick(t0 + ms(500));
    // The first sample with processes, 1 s after their baseline.
    let sample = worker.tick(t0 + ms(1500));
    assert_eq!(sample["interval"], json!(1000));
    let usage = sample["cpu"]["usage"].as_f64().unwrap();
    assert!((8.0..=20.0).contains(&usage), "{usage}");
    assert_eq!(sample["cpu"]["cores"].as_array().unwrap().len(), 20);
    assert!(sample["cpu"]["mhz"].as_u64().is_some_and(|mhz| (4100..=4300).contains(&mhz)));
    assert_eq!(sample["memory"]["total"], json!(31u64 << 30));
    assert_eq!(sample["memory"]["swapUsed"], json!(0));
    assert_eq!(sample["disks"][0], json!({ "mount": "/", "used": 412u64 << 30, "total": 931u64 << 30 }));
    assert_eq!(sample["disks"][1]["mount"], json!("/home"));
    assert_eq!(sample["network"]["iface"], json!("enp6s0"));
    assert_eq!(sample["network"]["hidden"], json!(14));
    assert_eq!(sample["gpu"]["memTotal"], json!(8u64 << 30));
    assert_eq!(sample["gpu"]["temp"], json!(61));
    assert_eq!(sample["sensors"], json!({ "nvme": 41.0 }));
    assert_eq!(sample["load"]["five"], json!(0.9));
    assert!(sample["load"]["uptime"].as_u64().unwrap() >= 273_600);
    let processes = sample["processes"].as_array().unwrap();
    assert_eq!(processes.len(), 4);
    assert_eq!(processes[0]["name"], json!("chrome"));
    // The numbers move a little each sample.
    assert_ne!(worker.tick(t0 + ms(3500))["cpu"], sample["cpu"]);
}

#[test]
fn a_hidden_gpu_is_false_in_the_reply_and_null_in_samples() {
    let mut worker = fake(false);
    let t0 = Instant::now();
    let reply = worker.watch(watch(&["gpu", "cpu"], 1000), t0);
    assert_eq!(reply, json!({ "gpu": false, "gpuName": "", "cores": 20 }));
    let sample = worker.tick(t0 + ms(500));
    assert_eq!(sample["gpu"], Value::Null);
    assert!(sample.get("gpu").is_some());
    assert!(sample["cpu"].is_object());
}
