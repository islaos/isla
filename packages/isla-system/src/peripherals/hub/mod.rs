//! The devices of every open node, and what happens to them.

mod apply;
mod node;
mod scan;

use serde_json::{Value, json};

pub use node::{Bus, Node};

use super::store::Store;

pub struct Hub {
    pub nodes: Vec<Node>,
    pub store: Store,
    /// Whether the island asked for events.
    pub watching: bool,
    sent: Option<Value>,
}

impl Hub {
    pub fn new(store: Store) -> Hub {
        Hub { nodes: Vec::new(), store, watching: false, sent: None }
    }

    /// Opens what is on a new node and applies what was remembered.
    pub fn add(&mut self, mut node: Node) {
        node.scan(&self.known());
        for device in &mut node.devices {
            apply::restore(&mut *node.link, &mut node.noticed, device, &self.store);
        }
        self.nodes.push(node);
    }

    fn known(&self) -> Vec<String> {
        self.nodes.iter().flat_map(|n| n.devices.iter().map(|d| d.id.clone())).collect()
    }

    pub fn snapshot(&self) -> Value {
        let mut devices: Vec<_> = self.nodes.iter().flat_map(|n| &n.devices).collect();
        devices.sort_by(|a, b| a.id.cmp(&b.id));
        json!({ "devices": devices.iter().map(|d| d.to_json()).collect::<Vec<_>>() })
    }

    /// The event to send, when watched and something changed.
    pub fn changed(&mut self) -> Option<Value> {
        if !self.watching {
            return None;
        }
        let now = self.snapshot();
        (self.sent.as_ref() != Some(&now)).then(|| {
            self.sent = Some(now.clone());
            now
        })
    }

    pub fn watch(&mut self, on: bool) {
        self.watching = on;
        self.sent = None;
    }

    /// Acts on what the nodes said unasked.
    pub fn settle(&mut self) {
        for at in 0..self.nodes.len() {
            let known = self.known();
            let node = &mut self.nodes[at];
            let Some(notice) = node.noticed.take() else { continue };
            node.heard(notice, &known, &self.store);
        }
    }

    /// The rare look: batteries, and whoever was away.
    pub fn tick(&mut self) {
        for at in 0..self.nodes.len() {
            let known = self.known();
            self.nodes[at].tick(&known, &self.store);
        }
    }
}
