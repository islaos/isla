//! One hidraw node: its link, its protocol and the devices behind it.

use std::time::Duration;

use super::super::device::Device;
use super::super::store::Store;
use super::super::wire::{Hidpp, Link, Notice, Wire, keep};
use super::apply;

#[derive(Clone, Debug)]
pub enum Bus {
    Hidpp,
    /// The report id and the headset's product name.
    Centurion(u8, String),
    /// A Keychron Link; the keyboard behind it changes.
    Receiver,
    /// A Keychron keyboard on its cable: its product id and name.
    Cable(u16, String),
    /// One on Bluetooth: its product id, name and address.
    Bluetooth(u16, String, String),
}

pub struct Node {
    pub key: String,
    pub bus: Bus,
    pub link: Box<dyn Link>,
    pub devices: Vec<Device>,
    pub noticed: Option<Notice>,
}

impl Node {
    pub fn new(key: &str, bus: Bus, link: Box<dyn Link>) -> Node {
        Node { key: key.to_string(), bus, link, devices: Vec::new(), noticed: None }
    }

    pub fn heard(&mut self, notice: Notice, known: &[String], store: &Store) {
        for device in &mut self.devices {
            let was = device.online;
            apply::refresh(&mut *self.link, &mut self.noticed, device);
            if device.online && (!was || notice == Notice::Joined) {
                apply::restore(&mut *self.link, &mut self.noticed, device, store);
            }
        }
        if self.devices.is_empty() || notice == Notice::Joined {
            self.discover(known, store);
        }
        // Whatever was said during these calls is already read.
        self.noticed = None;
    }

    fn discover(&mut self, known: &[String], store: &Store) {
        let before = self.devices.len();
        self.scan(known);
        for device in self.devices.iter_mut().skip(before) {
            apply::restore(&mut *self.link, &mut self.noticed, device, store);
        }
    }

    pub fn tick(&mut self, known: &[String], store: &Store) {
        for device in &mut self.devices {
            if !device.online {
                keep(&mut self.noticed, Notice::Changed);
                continue;
            }
            device.online = device.refresh_battery(&mut *self.link, &mut self.noticed).is_ok();
        }
        if self.devices.is_empty() {
            self.discover(known, store);
        }
        if let Some(notice) = self.noticed.take() {
            self.heard(notice, known, store);
        }
    }

    /// Reads what arrived unasked, without waiting.
    pub fn drain(&mut self) -> std::io::Result<()> {
        while let Some(frame) = self.link.recv(Duration::ZERO)? {
            let wires = self.devices.iter().filter_map(|d| d.wire.notice(&frame));
            let mut notice = wires.reduce(|a, b| if a == Notice::Joined { a } else { b });
            if self.devices.is_empty() {
                notice = self.stranger(&frame);
            }
            if let Some(notice) = notice {
                keep(&mut self.noticed, notice);
            }
        }
        Ok(())
    }

    /// Whether a frame from a node with no device means one may be there now.
    fn stranger(&self, frame: &[u8]) -> Option<Notice> {
        match self.bus {
            Bus::Hidpp => (1..=6).find_map(|device| Hidpp { device }.notice(frame)),
            Bus::Centurion(..) => Some(Notice::Joined),
            _ => None,
        }
    }
}
