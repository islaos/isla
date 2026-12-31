//! The transport to one monitor: the trait the protocol talks through, and
//! the real `/dev/i2c-N` behind it.

use std::fs::{File, OpenOptions};
use std::io::{self, Read, Write};
use std::os::fd::AsRawFd;
use std::path::Path;
use std::time::Duration;

use super::controls::Fail;
use super::sysfs;

/// `ioctl` request choosing the address later reads and writes go to.
const I2C_SLAVE: libc::Ioctl = 0x0703;
const DDC_ADDRESS: libc::c_ulong = 0x37;
const EDID_ADDRESS: libc::c_ulong = 0x50;

pub trait Link {
    fn send(&mut self, frame: &[u8]) -> io::Result<()>;
    fn receive(&mut self, reply: &mut [u8]) -> io::Result<()>;

    /// The time a monitor needs between messages.
    fn pause(&mut self, time: Duration) {
        std::thread::sleep(time);
    }
}

pub struct Device(File);

impl Link for Device {
    fn send(&mut self, frame: &[u8]) -> io::Result<()> {
        self.0.write_all(frame)
    }

    fn receive(&mut self, reply: &mut [u8]) -> io::Result<()> {
        self.0.read_exact(reply)
    }
}

impl Device {
    fn address(&self, address: libc::c_ulong) -> io::Result<()> {
        // SAFETY: I2C_SLAVE takes an integer, and the descriptor is open.
        let done = unsafe { libc::ioctl(self.0.as_raw_fd(), I2C_SLAVE, address) };
        if done < 0 { Err(io::Error::last_os_error()) } else { Ok(()) }
    }

    /// The first EDID block, read from the screen itself.
    fn edid(&mut self) -> io::Result<[u8; 128]> {
        self.address(EDID_ADDRESS)?;
        self.send(&[0])?;
        let mut block = [0; 128];
        self.receive(&mut block)?;
        Ok(block)
    }
}

fn device(bus: u64) -> io::Result<Device> {
    OpenOptions::new().read(true).write(true).open(format!("/dev/i2c-{bus}")).map(Device)
}

/// The monitor on `bus`, and whether AOC made it. Only a bus of a connected
/// screen is opened, never any other (RAM and board chips sit on some).
pub fn open(bus: u64) -> Result<(Device, bool), Fail> {
    let read_edid = || device(bus).and_then(|mut device| device.edid()).ok();
    let edid = sysfs::edid_of(Path::new("/sys"), bus, read_edid)
        .ok_or_else(|| Fail::new("notFound", "no connected screen on this bus"))?;
    let link = device(bus).and_then(|link| link.address(DDC_ADDRESS).map(|()| link));
    let link = link.map_err(|error| Fail::new("failed", &error.to_string()))?;
    Ok((link, sysfs::manufacturer(&edid).as_deref() == Some("AOC")))
}
