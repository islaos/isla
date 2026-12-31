//! The hub with the fake devices: reading, writing, sleeping, coming back.

use serde_json::{Value, json};

use crate::peripherals::fake::{Headset, Mouse, Shared, headset_node, lock, mouse_node, shared};
use crate::peripherals::hub::Hub;
use crate::peripherals::store::Store;

const MOUSE: &str = "mouse-fa4e0001";
const HEADSET: &str = "headset-53414e44424f58";

fn hub() -> (Hub, Shared<Mouse>, Shared<Headset>) {
    let (mouse, headset) = (shared::<Mouse>(), shared::<Headset>());
    let mut hub = Hub::new(Store::default());
    hub.add(mouse_node(&mouse));
    hub.add(headset_node(&headset));
    (hub, mouse, headset)
}

fn control(hub: &Hub, device: &str, id: &str) -> Value {
    let snapshot = hub.snapshot();
    let devices = snapshot["devices"].as_array().unwrap();
    let device = devices.iter().find(|d| d["id"] == device).unwrap();
    let controls = device["controls"].as_array().unwrap();
    controls.iter().find(|c| c["id"] == id).unwrap().clone()
}

fn code(hub: &mut Hub, device: &str, id: &str, value: Value) -> &'static str {
    hub.set(device, id, &value).err().map_or("ok", |(code, _)| code)
}

#[test]
fn reads_every_control_between_other_programs_replies() {
    let (mut hub, mouse, _headset) = hub();
    lock(&mouse).device.noise = true;
    hub.tick();
    assert_eq!(control(&hub, MOUSE, "dpi")["value"], 1600);
    assert_eq!(control(&hub, MOUSE, "dpi")["blockedBy"], "onboardProfile");
    assert_eq!(control(&hub, MOUSE, "reportRate")["value"], "hz1000");
    assert_eq!(control(&hub, MOUSE, "actuationLeft")["value"], 2);
    assert_eq!(control(&hub, MOUSE, "hapticsRight")["max"], 5);
    assert_eq!(control(&hub, HEADSET, "sidetone")["max"], 9);
    assert_eq!(control(&hub, HEADSET, "autoSleep")["value"], 30);
    assert_eq!(control(&hub, HEADSET, "equalizer")["labels"][0], "20 Hz");
    assert_eq!(control(&hub, HEADSET, "equalizer")["values"], json!([0, 0, 0, 0, 0, 0, 0, 0, 0, 0]));
}

#[test]
fn writes_what_fits_and_refuses_the_rest() {
    let (mut hub, mouse, headset) = hub();
    assert_eq!(code(&mut hub, "mouse-0", "dpi", json!(800)), "notFound");
    assert_eq!(code(&mut hub, MOUSE, "warp", json!(1)), "notFound");
    assert_eq!(code(&mut hub, MOUSE, "dpi", json!(800)), "invalid", "blocked");
    assert_eq!(code(&mut hub, MOUSE, "actuationLeft", json!(11)), "invalid");
    assert_eq!(lock(&mouse).device.writes, 0);
    assert_eq!(code(&mut hub, MOUSE, "onboardProfile", json!(false)), "ok");
    assert_eq!(code(&mut hub, MOUSE, "dpi", json!(826)), "ok");
    assert_eq!(control(&hub, MOUSE, "dpi")["value"], 850, "the sensor's nearest");
    assert_eq!(code(&mut hub, MOUSE, "rapidTriggerRight", json!(4)), "ok");
    assert_eq!(lock(&mouse).device.buttons[1], [1, 8, 4 << 2 | 1, 4], "the rest stays");
    assert_eq!(code(&mut hub, HEADSET, "equalizer", json!([6, 0, 0, 0, 0, 0, 0, 0, 0, -6])), "ok");
    assert_eq!(lock(&headset).device.gains[0], 240);
    assert_eq!(lock(&headset).device.gains[9], 0);
    assert_eq!(code(&mut hub, HEADSET, "sidetone", json!(4)), "ok");
    assert_eq!(code(&mut hub, HEADSET, "micMute", json!(true)), "ok");
    assert!(hub.store.get(HEADSET, "micMute").is_none(), "never remembered");
    assert_eq!(hub.store.get(HEADSET, "sidetone"), Some(&json!(4)));
}

#[test]
fn a_sleeping_device_goes_offline_and_gets_its_values_back() {
    let (mut hub, mouse, _headset) = hub();
    hub.watch(true);
    assert!(hub.changed().is_some());
    assert_eq!(code(&mut hub, MOUSE, "onboardProfile", json!(false)), "ok");
    assert_eq!(code(&mut hub, MOUSE, "dpi", json!(800)), "ok");
    assert!(hub.changed().is_some());
    lock(&mouse).device.asleep = true;
    lock(&mouse).inbox.push_back(vec![0x10, 1, 0x41, 4, 0x42, 0xbd, 0x40]);
    hub.nodes[0].drain().unwrap();
    hub.settle();
    assert_eq!(hub.changed().unwrap()["devices"][1]["online"], false);
    assert_eq!(code(&mut hub, MOUSE, "dpi", json!(900)), "offline");
    // It comes back as it powers on: the profile in memory, its own dpi.
    lock(&mouse).device = Mouse::default();
    lock(&mouse).inbox.push_back(vec![0x10, 1, 0x41, 4, 0x02, 0xbd, 0x40]);
    hub.nodes[0].drain().unwrap();
    hub.settle();
    let restored = {
        let mouse = &lock(&mouse).device;
        (mouse.onboard, mouse.dpi)
    };
    assert_eq!(restored, (2, 800));
    assert_eq!(hub.changed().unwrap()["devices"][1]["online"], true);
}

#[test]
fn a_device_asleep_at_start_appears_when_it_speaks_and_nothing_else_is_written() {
    let mouse = shared::<Mouse>();
    lock(&mouse).device.asleep = true;
    let mut hub = Hub::new(Store::default());
    hub.add(mouse_node(&mouse));
    assert_eq!(hub.snapshot()["devices"], json!([]));
    lock(&mouse).device.asleep = false;
    lock(&mouse).inbox.push_back(vec![0x10, 1, 0x41, 4, 0x02, 0xbd, 0x40]);
    hub.nodes[0].drain().unwrap();
    hub.settle();
    assert_eq!(hub.snapshot()["devices"][0]["id"], MOUSE);
    assert_eq!(lock(&mouse).device.writes, 0);
}
