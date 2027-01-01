//! Finding the devices behind a node.

use std::time::Duration;

use super::super::device::{Device, keyboard, open_headset, open_mouse};
use super::super::wire::{Centurion, Fail, Hidpp, Notice, Raw, Session, Wire};
use super::node::{Bus, Node};

/// The receiver's own index (a wired device), then its pairing slots.
const INDICES: [u8; 7] = [0xff, 1, 2, 3, 4, 5, 6];
const PROBE: Duration = Duration::from_millis(8);

impl Node {
    /// Adds the devices not yet held here or (`known`) elsewhere.
    pub fn scan(&mut self, known: &[String]) {
        let found = match self.bus.clone() {
            Bus::Hidpp => INDICES.iter().filter_map(|&at| self.mouse(at)).collect(),
            Bus::Centurion(report, name) => self.headset(report, &name).into_iter().collect::<Vec<_>>(),
            Bus::Receiver => keyboard::receiver(&mut self.raw()).into_iter().collect(),
            Bus::Cable(product, name) => vec![keyboard::cable(&mut self.raw(), product, &name)],
            Bus::Bluetooth(product, name, at) => vec![keyboard::bluetooth(product, &name, &at)],
        };
        for device in found {
            let held = self.devices.iter().any(|d| d.id == device.id);
            // A keyboard is held once per connection (Hub::snapshot picks).
            if !held && (device.connection.is_some() || !known.contains(&device.id)) {
                self.devices.push(device);
            }
        }
    }

    fn raw(&mut self) -> Session<'_> {
        Session { link: &mut *self.link, wire: &Raw, noticed: &mut self.noticed }
    }

    /// Asks a receiver, which says nothing by itself, who is connected now.
    pub fn look(&mut self) {
        if !matches!(self.bus, Bus::Receiver) {
            return;
        }
        let now = keyboard::connected(&mut self.raw()).ok().flatten().map(keyboard::id);
        let held = self.devices.first().filter(|d| d.online).map(|d| d.id.clone());
        if now == held {
            return;
        }
        if now.is_some() {
            self.devices.retain(|d| Some(&d.id) == now.as_ref());
        }
        self.noticed = Some(Notice::Changed);
    }

    fn mouse(&mut self, index: u8) -> Option<Device> {
        let wire = Hidpp { device: index };
        let mut session = Session { link: &mut *self.link, wire: &wire, noticed: &mut self.noticed };
        // Root's ping: an empty slot or a sleeping device ends here.
        session.call(0, 1, &[0, 0, 0x5a]).ok()?;
        open_mouse(&mut session, index).unwrap_or_else(|fail| report(&self.key, fail))
    }

    fn headset(&mut self, report_id: u8, name: &str) -> Option<Device> {
        let mut wire = Centurion { report: report_id, address: 0, bridge: None };
        if report_id == 0x50 {
            wire.address = self.address(wire)?;
        }
        let mut session = Session { link: &mut *self.link, wire: &wire, noticed: &mut self.noticed };
        open_headset(&mut session, wire, name).unwrap_or_else(|fail| report(&self.key, fail))
    }

    /// A 0x50 dongle answers only its own address: ping them all.
    fn address(&mut self, mut wire: Centurion) -> Option<u8> {
        (0..=u8::MAX).find(|&address| {
            wire.address = address;
            let ping = wire.request(0, 1, &[0, 0, 0x5a]);
            let sent = ping.is_some_and(|ping| self.link.send(&ping).is_ok());
            let answer = sent.then(|| self.link.recv(PROBE).ok().flatten()).flatten();
            answer.is_some_and(|a| a.starts_with(&[0x50, address]))
        })
    }
}

fn report(key: &str, fail: Fail) -> Option<Device> {
    eprintln!("isla-system: peripherals: {key}: {fail:?}");
    None
}
