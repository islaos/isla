//! A Keychron keyboard moving between its connections, with and without a
//! battery to read.

use serde_json::{Value, json};

use crate::peripherals::fake::{FakeLink, Keyboard, Shared, lock, receiver_node, shared};
use crate::peripherals::host::keychron;
use crate::peripherals::hub::{Bus, Hub, Node};
use crate::peripherals::store::Store;

const ID: &str = "keyboard-34340e20";

fn hub() -> (Hub, Shared<Keyboard>) {
    let keyboard = shared::<Keyboard>();
    let mut hub = Hub::new(Store::default());
    hub.add(receiver_node(&keyboard));
    (hub, keyboard)
}

fn cable() -> (Node, Shared<Keyboard>) {
    let keyboard = shared::<Keyboard>();
    let bus = Bus::Cable(0x0e20, "Keychron K2 HE".into());
    (Node::new("cable", bus, Box::new(FakeLink(keyboard.clone()))), keyboard)
}

/// The only keyboard listed.
fn only(hub: &Hub) -> Value {
    let snapshot = hub.snapshot();
    let devices = snapshot["devices"].as_array().unwrap();
    assert_eq!(devices.len(), 1);
    devices[0].clone()
}

fn look(hub: &mut Hub) {
    hub.look();
    hub.settle();
}

#[test]
fn reads_the_keyboard_behind_the_receiver() {
    let (hub, _keyboard) = hub();
    let found = only(&hub);
    assert_eq!(found["id"], ID);
    assert_eq!(found["name"], "Keychron K2 HE");
    assert_eq!(found["connection"], "receiver");
    assert_eq!(found["battery"], json!({ "percent": 64, "charging": false }));
}

#[test]
fn stock_firmware_is_online_without_a_battery() {
    let (mut hub, keyboard) = hub();
    lock(&keyboard).device.battery = None;
    hub.tick();
    let found = only(&hub);
    assert_eq!(found["online"], true);
    assert_eq!(found["battery"], Value::Null);
}

#[test]
fn a_look_follows_the_keyboard_leaving_and_coming_back() {
    let (mut hub, keyboard) = hub();
    lock(&keyboard).device.connected = false;
    look(&mut hub);
    let away = only(&hub);
    assert_eq!(away["online"], false);
    assert_eq!(away["battery"]["percent"], 64, "the last reading stays");
    lock(&keyboard).device = Keyboard { connected: true, battery: Some((70, 1)) };
    look(&mut hub);
    assert_eq!(only(&hub)["battery"], json!({ "percent": 70, "charging": true }));
}

#[test]
fn a_keyboard_off_at_start_appears_on_a_look() {
    let keyboard = shared::<Keyboard>();
    lock(&keyboard).device.connected = false;
    let mut hub = Hub::new(Store::default());
    hub.add(receiver_node(&keyboard));
    assert_eq!(hub.snapshot()["devices"], json!([]));
    lock(&keyboard).device.connected = true;
    look(&mut hub);
    assert_eq!(only(&hub)["id"], ID);
}

#[test]
fn one_keyboard_is_listed_where_it_is_now() {
    let (mut hub, keyboard) = hub();
    hub.add(cable().0);
    assert_eq!(only(&hub)["connection"], "cable", "before the receiver noticed");
    lock(&keyboard).device.connected = false;
    look(&mut hub);
    assert_eq!(only(&hub)["connection"], "cable");
    hub.nodes.pop();
    lock(&keyboard).device.connected = true;
    look(&mut hub);
    assert_eq!(only(&hub)["connection"], "receiver");
}

#[test]
fn tells_keychron_nodes_apart() {
    let raw = [0x06, 0x60, 0xff, 0x09, 0x61];
    let bus = |id, uniq, descriptor: &[u8]| keychron::bus(id, "Keychron  Keychron K2 HE ", uniq, descriptor);
    assert!(matches!(bus("0003:00003434:0000D030", "", &raw), Some(Bus::Receiver)));
    assert!(bus("0003:00003434:0000D030", "", &[0x05, 0x8c]).is_none(), "its other interfaces");
    assert!(bus("0003:00003434:0000D033", "", &raw).is_none(), "a mouse");
    assert!(bus("0003:0000046D:00000E20", "", &raw).is_none());
    let cable = bus("0003:00003434:00000E20", "", &raw);
    assert!(matches!(cable, Some(Bus::Cable(0x0e20, name)) if name == "Keychron K2 HE"));
    let bluetooth = bus("0005:00003434:00000E20", "aa:bb:cc:dd:ee:ff", &[0x05, 0x01]);
    assert!(matches!(bluetooth, Some(Bus::Bluetooth(_, _, at)) if at == "AA:BB:CC:DD:EE:FF"));
}
