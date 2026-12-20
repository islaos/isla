//! `org.bluez.Agent1`: what bluetoothd asks while a device pairs or wants a
//! profile. Only bluetoothd itself may call it; every request goes to the
//! island (ask.rs), except AuthorizeService for a paired and trusted
//! device, which is allowed at once as GNOME does.

mod guard;

use zbus::interface;
use zbus::message::Header;
use zbus::zvariant::OwnedObjectPath;

use super::ask::{self, Shown};
use super::table::{Answer, Kind};
use super::words::{passkey, service_name, show_passkey};
use super::{device, manager, table};
use guard::{AgentError, accepted, guard, refuse, shown};

pub struct Agent;

#[interface(name = "org.bluez.Agent1")]
impl Agent {
    async fn release(&self, #[zbus(header)] header: Header<'_>) {
        if guard(&header).is_ok() {
            manager::released();
        }
    }

    async fn request_pin_code(
        &self,
        #[zbus(header)] header: Header<'_>,
        #[zbus(connection)] conn: &zbus::Connection,
        device: OwnedObjectPath,
    ) -> Result<String, AgentError> {
        guard(&header)?;
        match ask::ask(conn, Kind::PinCode, &device, Shown::default()).await {
            Answer::Accept(Some(pin)) => Ok(pin),
            other => Err(refuse(&other)),
        }
    }

    async fn display_pin_code(
        &self,
        #[zbus(header)] header: Header<'_>,
        #[zbus(connection)] conn: &zbus::Connection,
        device: OwnedObjectPath,
        pincode: String,
    ) -> Result<(), AgentError> {
        guard(&header)?;
        shown(ask::display(conn, Kind::DisplayPinCode, device, pincode))
    }

    async fn request_passkey(
        &self,
        #[zbus(header)] header: Header<'_>,
        #[zbus(connection)] conn: &zbus::Connection,
        device: OwnedObjectPath,
    ) -> Result<u32, AgentError> {
        guard(&header)?;
        match ask::ask(conn, Kind::Passkey, &device, Shown::default()).await {
            Answer::Accept(Some(text)) => passkey(&text).ok_or_else(|| refuse(&Answer::Decline)),
            other => Err(refuse(&other)),
        }
    }

    async fn display_passkey(
        &self,
        #[zbus(header)] header: Header<'_>,
        #[zbus(connection)] conn: &zbus::Connection,
        device: OwnedObjectPath,
        passkey: u32,
        _entered: u16,
    ) -> Result<(), AgentError> {
        guard(&header)?;
        shown(ask::display(conn, Kind::DisplayPasskey, device, show_passkey(passkey)))
    }

    async fn request_confirmation(
        &self,
        #[zbus(header)] header: Header<'_>,
        #[zbus(connection)] conn: &zbus::Connection,
        device: OwnedObjectPath,
        passkey: u32,
    ) -> Result<(), AgentError> {
        guard(&header)?;
        let shown = Shown { code: Some(show_passkey(passkey)), service: None };
        accepted(ask::ask(conn, Kind::Confirm, &device, shown).await)
    }

    async fn request_authorization(
        &self,
        #[zbus(header)] header: Header<'_>,
        #[zbus(connection)] conn: &zbus::Connection,
        device: OwnedObjectPath,
    ) -> Result<(), AgentError> {
        guard(&header)?;
        accepted(ask::ask(conn, Kind::Authorize, &device, Shown::default()).await)
    }

    async fn authorize_service(
        &self,
        #[zbus(header)] header: Header<'_>,
        #[zbus(connection)] conn: &zbus::Connection,
        device: OwnedObjectPath,
        uuid: String,
    ) -> Result<(), AgentError> {
        guard(&header)?;
        if device::trusted(conn, &device).await {
            return Ok(());
        }
        let shown = Shown { code: None, service: Some(service_name(&uuid)) };
        accepted(ask::ask(conn, Kind::Service, &device, shown).await)
    }

    async fn cancel(&self, #[zbus(header)] header: Header<'_>) {
        if guard(&header).is_ok() {
            table().cancel(std::time::Instant::now());
        }
    }
}
