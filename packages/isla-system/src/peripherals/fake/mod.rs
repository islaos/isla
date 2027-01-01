//! An in-memory mouse, headset and keyboard speaking the real protocols: what a
//! sandbox shows and what the tests drive.

mod dongle;
mod headset;
mod keyboard;
mod mouse;

use std::collections::VecDeque;
use std::io;
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::Duration;

pub use headset::Headset;
pub use keyboard::Keyboard;
pub use mouse::Mouse;

use super::hub::{Bus, Node};
use super::wire::Link;

/// Turns one report into the reports that come back.
pub trait Answer: Send {
    fn answer(&mut self, report: &[u8], inbox: &mut VecDeque<Vec<u8>>);
}

pub struct Fake<T> {
    pub device: T,
    pub inbox: VecDeque<Vec<u8>>,
}

pub type Shared<T> = Arc<Mutex<Fake<T>>>;

pub fn shared<T: Default>() -> Shared<T> {
    Arc::new(Mutex::new(Fake { device: T::default(), inbox: VecDeque::new() }))
}

pub fn lock<T>(shared: &Shared<T>) -> MutexGuard<'_, Fake<T>> {
    shared.lock().unwrap_or_else(|e| e.into_inner())
}

pub struct FakeLink<T>(pub Shared<T>);

impl<T: Answer> Link for FakeLink<T> {
    fn send(&mut self, report: &[u8]) -> io::Result<()> {
        let fake = &mut *lock(&self.0);
        fake.device.answer(report, &mut fake.inbox);
        Ok(())
    }

    fn recv(&mut self, _: Duration) -> io::Result<Option<Vec<u8>>> {
        Ok(lock(&self.0).inbox.pop_front())
    }
}

pub fn mouse_node(mouse: &Shared<Mouse>) -> Node {
    Node::new("fake-mouse", Bus::Hidpp, Box::new(FakeLink(mouse.clone())))
}

pub fn headset_node(headset: &Shared<Headset>) -> Node {
    let bus = Bus::Centurion(0x50, "Sandbox Headset".into());
    Node::new("fake-headset", bus, Box::new(FakeLink(headset.clone())))
}

pub fn receiver_node(keyboard: &Shared<Keyboard>) -> Node {
    Node::new("fake-receiver", Bus::Receiver, Box::new(FakeLink(keyboard.clone())))
}

pub fn nodes() -> Vec<Node> {
    vec![mouse_node(&shared()), headset_node(&shared()), receiver_node(&shared())]
}
