//! The agent's errors and the checks every method starts with.

use zbus::message::Header;

use super::manager;
use super::table::Answer;

#[derive(zbus::DBusError, Debug)]
#[zbus(prefix = "org.bluez.Error")]
pub enum AgentError {
    #[zbus(error)]
    ZBus(zbus::Error),
    Rejected(String),
    Canceled(String),
}

pub type Reply<T> = Result<T, AgentError>;

pub fn refuse(answer: &Answer) -> AgentError {
    match answer {
        Answer::Cancelled => AgentError::Canceled("Canceled".into()),
        _ => AgentError::Rejected("Rejected".into()),
    }
}

/// Calls from anyone but bluetoothd are refused: another process on the
/// system bus must never put a card on the island.
pub fn guard(header: &Header<'_>) -> Reply<()> {
    let sender = header.sender().map(|s| s.as_str());
    if manager::allowed(manager::owner().as_deref(), sender) {
        Ok(())
    } else {
        Err(AgentError::Rejected("Not bluetoothd".into()))
    }
}

pub fn accepted(answer: Answer) -> Reply<()> {
    match answer {
        Answer::Accept(_) => Ok(()),
        other => Err(refuse(&other)),
    }
}

/// A display the table let through, or a refusal that stops the pairing.
pub fn shown(on_island: bool) -> Reply<()> {
    if on_island { Ok(()) } else { Err(refuse(&Answer::Decline)) }
}
