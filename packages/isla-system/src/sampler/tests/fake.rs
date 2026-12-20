//! Fake mode's samples: every kind answers, and a hidden GPU is null.

use std::time::Instant;

use serde_json::{Value, json};

use super::super::fake::GPU_NAME;
use super::worker::{ALL, fake, ms, watch};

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
