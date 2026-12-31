//! Which nodes there are: the machine's, or a sandbox's fakes.

mod hidraw;
mod hotplug;
mod sysfs;

use std::os::fd::{AsRawFd, OwnedFd};
use std::path::Path;
use std::time::Duration;

#[cfg(test)]
pub use sysfs::{bus, parse};

use super::fake;
use super::hub::{Hub, Node};
use hotplug::Hotplug;

pub struct Host {
    /// None inside a sandbox, where nothing of the machine's is looked at.
    hotplug: Option<Hotplug>,
}

impl Host {
    pub fn fake(hub: &mut Hub) -> Host {
        for node in fake::nodes() {
            hub.add(node);
        }
        Host { hotplug: None }
    }

    pub fn real(hub: &mut Hub) -> Host {
        let watch = Hotplug::new(Path::new("/dev"));
        let hotplug = watch.map_err(|e| eprintln!("isla-system: peripherals: hotplug: {e}")).ok();
        reconcile(hub);
        Host { hotplug }
    }

    /// Reads everything that arrived; nodes that fail are gone.
    pub fn gather(&mut self, hub: &mut Hub) {
        let mut left = false;
        hub.nodes.retain_mut(|node| {
            let alive = node.drain().is_ok();
            left |= !alive;
            alive
        });
        if self.hotplug.as_mut().is_some_and(Hotplug::read) || left {
            reconcile(hub);
        }
    }
}

/// Drops the nodes that went and opens the new ones. One without access yet
/// is tried again when udev changes it.
fn reconcile(hub: &mut Hub) {
    let found = sysfs::discover(Path::new("/sys/class/hidraw"));
    hub.nodes.retain(|node| found.iter().any(|f| f.key == node.key));
    for found in found {
        if hub.nodes.iter().any(|node| node.key == found.key) {
            continue;
        }
        match hidraw::Hidraw::open(&Path::new("/dev").join(&found.dev)) {
            Ok(link) => hub.add(Node::new(&found.key, found.bus, Box::new(link))),
            Err(error) => eprintln!("isla-system: peripherals: {}: {error}", found.dev),
        }
    }
}

/// Sleeps until a node, `/dev` or a request has something, or `timeout`.
/// True when a node or `/dev` has.
pub fn poll(hub: &mut Hub, host: &mut Host, wake: &OwnedFd, timeout: Duration) -> bool {
    let hotplug = host.hotplug.as_ref().map(Hotplug::fd);
    let nodes = hub.nodes.iter().filter_map(|node| node.link.fd());
    let mut fds: Vec<libc::pollfd> = std::iter::once(wake.as_raw_fd())
        .chain(hotplug)
        .chain(nodes)
        .map(|fd| libc::pollfd { fd, events: libc::POLLIN, revents: 0 })
        .collect();
    let ms = i32::try_from(timeout.as_millis()).unwrap_or(i32::MAX);
    // SAFETY: as many valid pollfds as the length says.
    let ready = unsafe { libc::poll(fds.as_mut_ptr(), fds.len() as libc::nfds_t, ms) };
    if ready <= 0 {
        return false;
    }
    if fds[0].revents != 0 {
        let mut byte = [0u8; 64];
        // SAFETY: a valid buffer of the length given; the pipe is readable.
        let _ = unsafe { libc::read(wake.as_raw_fd(), byte.as_mut_ptr().cast(), byte.len()) };
    }
    fds[1..].iter().any(|fd| fd.revents != 0)
}
