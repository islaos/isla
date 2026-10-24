//! `org.bluez.Agent1`: what bluetoothd asks while a device pairs or wants a
//! profile. Only bluetoothd itself may call it; every request goes to the
//! island (ask.rs), except AuthorizeService for a paired and trusted
//! device, which is allowed at once as GNOME does.

use zbus::interface;
use zbus::message::Header;
use zbus::zvariant::OwnedObjectPath;

use super::ask::{self, Shown};
use super::table::{Answer, Kind};
use super::words::{passkey, service_name, show_passkey};
use super::{device, manager, table};

#[derive(zbus::DBusError, Debug)]
#[zbus(prefix = "org.bluez.Error")]
pub enum AgentError {
    #[zbus(error)]
    ZBus(zbus::Error),
    Rejected(String),
    Canceled(String),
}

type Reply<T> = Result<T, AgentError>;

fn refuse(answer: &Answer) -> AgentError {
    match answer {
        Answer::Cancelled => AgentError::Canceled("Canceled".into()),
        _ => AgentError::Rejected("Rejected".into()),
    }
}

/// Calls from anyone but bluetoothd are refused: another process on the
/// system bus must never put a card on the island.
fn guard(header: &Header<'_>) -> Reply<()> {
    let sender = header.sender().map(|s| s.as_str());
    if manager::allowed(manager::owner().as_deref(), sender) {
        Ok(())
    } else {
        Err(AgentError::Rejected("Not bluetoothd".into()))
    }
}

fn accepted(answer: Answer) -> Reply<()> {
    match answer {
        Answer::Accept(_) => Ok(()),
        other => Err(refuse(&other)),
    }
}

/// A display the table let through, or a refusal that stops the pairing.
fn shown(on_island: bool) -> Reply<()> {
    if on_island { Ok(()) } else { Err(refuse(&Answer::Decline)) }
}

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
