//! The areas the helper serves and the routing of a request to the one that
//! answers it.

use zbus::blocking::Connection;

use crate::proto::Req;
use crate::{
    audio, bluez, camera, games, login, monitors, peripherals, polkit, power, sampler, tailscale, wallhaven,
    workshop,
};

pub struct Areas {
    /// The System glance's sampler: no bus, so present everywhere.
    pub sampler: sampler::Sampler,
    /// Tailscale's LocalAPI: no bus, fenced by its socket's path.
    pub tailscale: tailscale::Tailscale,
    /// The camera holders: no bus, fenced by its directory.
    pub camera: camera::Camera,
    /// Wallhaven through curl: no bus, fenced by its fake socket.
    pub wallhaven: wallhaven::Wallhaven,
    /// The Workshop through curl and the Steam root: fenced like Wallhaven.
    pub workshop: workshop::Workshop,
    /// Settings > Games: MangoHud's files, the Steam games installed and
    /// running; fenced by the config home, the Steam root and a fixture.
    pub games: games::Games,
    /// Logitech mice and headsets on hidraw: fakes inside a sandbox.
    pub peripherals: peripherals::Peripherals,
    pub bluez: Option<bluez::Bluez>,
    pub polkit: Option<polkit::Polkit>,
    /// The system connection of the session actions and the power holds,
    /// kept for the whole process: the holds live as long as it does.
    pub system: Option<Connection>,
    pub power: Option<power::Power>,
}

/// Games, then the areas that drive the user's own devices.
fn dispatch_hardware(areas: &Areas, req: Req) -> Result<(), Req> {
    let Err(rest) = areas.games.handle(req) else { return Ok(()) };
    areas.peripherals.handle(rest)
}

pub fn dispatch(areas: &Areas, mut req: Req) {
    let Err(rest) = areas.sampler.handle(req) else { return };
    req = rest;
    let Err(rest) = audio::handle(req).or_else(monitors::handle) else { return };
    req = rest;
    let Err(rest) = areas.tailscale.handle(req) else { return };
    req = rest;
    let Err(rest) = areas.camera.handle(req) else { return };
    req = rest;
    let Err(rest) = areas.wallhaven.handle(req) else { return };
    req = rest;
    let Err(rest) = areas.workshop.handle(req) else { return };
    req = rest;
    let Err(rest) = dispatch_hardware(areas, req) else { return };
    req = rest;
    if let Some(bluez) = &areas.bluez {
        let Err(rest) = bluez.handle(req) else { return };
        req = rest;
    }
    if let Some(polkit) = &areas.polkit {
        let Err(rest) = polkit.handle(req) else { return };
        req = rest;
    }
    if let Some(conn) = &areas.system {
        let Err(rest) = login::handle(conn, req) else { return };
        req = rest;
    }
    if let Some(power) = &areas.power {
        let Err(rest) = power.handle(req) else { return };
        req = rest;
    }
    match req.cmd.as_str() {
        "answer" | "pair" | "cancelPair" | "agent" | "session" | "hold" | "release" | "polkitAnswer"
        | "polkitIdentity" | "polkitCancel" | "polkitResolve" => {
            req.fail("offline", "no system bus or no polkit agent")
        }
        _ => {
            let message = format!("unknown command {}", req.cmd);
            req.fail("unknown", &message);
        }
    }
}
