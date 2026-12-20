//! What BlueZ asks the agent (`Kind`), how a request ended (`Answer`), why one
//! was refused, and how the island's answer is judged (`decide`).

use super::super::words::{passkey, valid_pin};

/// What BlueZ asks the agent.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    /// RequestConfirmation: both sides show the same passkey.
    Confirm,
    /// RequestAuthorization: an incoming pairing without a code.
    Authorize,
    /// AuthorizeService: a device that is not trusted wants a profile.
    Service,
    /// RequestPinCode: the user types the device's PIN.
    PinCode,
    /// RequestPasskey: the user types the device's 6 digit passkey.
    Passkey,
    /// DisplayPasskey: the user types this passkey on the device.
    DisplayPasskey,
    /// DisplayPinCode: the user types this PIN on the device.
    DisplayPinCode,
}

impl Kind {
    pub fn name(self) -> &'static str {
        match self {
            Kind::Confirm => "confirm",
            Kind::Authorize => "authorize",
            Kind::Service => "service",
            Kind::PinCode => "pinCode",
            Kind::Passkey => "passkey",
            Kind::DisplayPasskey => "displayPasskey",
            Kind::DisplayPinCode => "displayPinCode",
        }
    }

    /// BlueZ waits for the answer (the display kinds are answered at once
    /// and only shown until the pairing ends).
    pub fn waits(self) -> bool {
        !matches!(self, Kind::DisplayPasskey | Kind::DisplayPinCode)
    }
}

/// How a request ended.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Answer {
    /// The user accepted; the PIN or passkey they typed for the entry kinds.
    Accept(Option<String>),
    Decline,
    /// BlueZ called Cancel.
    Cancelled,
    /// Nobody answered in time.
    Timeout,
    /// The island went away (stdin closed).
    Closed,
    /// The pairing it belonged to ended (display kinds).
    Ended,
}

impl Answer {
    /// The `withdrawn` reason the island hears, for every end it did not
    /// choose itself.
    pub fn reason(&self) -> Option<&'static str> {
        match self {
            Answer::Accept(_) | Answer::Decline => None,
            Answer::Cancelled => Some("cancelled"),
            Answer::Timeout => Some("timeout"),
            Answer::Closed => Some("closed"),
            Answer::Ended => Some("ended"),
        }
    }
}

/// Why a request never reached the island (BlueZ hears a rejection).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Refusal {
    /// The device already has a request on the island.
    Busy,
    /// The device, or every device together, asked too often.
    Flood,
    /// Too many requests are waiting.
    Full,
}

impl Refusal {
    pub fn name(self) -> &'static str {
        match self {
            Refusal::Busy => "busy",
            Refusal::Flood => "flood",
            Refusal::Full => "full",
        }
    }
}

/// The island's `answer {accept, pin}` for a request of `kind`: only an
/// explicit accept, with a PIN or passkey of the right shape for the entry
/// kinds, accepts. Err is the shape fault (the request keeps waiting).
pub fn decide(kind: Kind, accept: Option<bool>, pin: &str) -> Result<Answer, &'static str> {
    if accept != Some(true) {
        return Ok(Answer::Decline);
    }
    match kind {
        Kind::PinCode if valid_pin(pin) => Ok(Answer::Accept(Some(pin.to_owned()))),
        Kind::Passkey if passkey(pin).is_some() => Ok(Answer::Accept(Some(pin.to_owned()))),
        Kind::PinCode | Kind::Passkey => Err("the PIN or passkey has the wrong shape"),
        _ => Ok(Answer::Accept(None)),
    }
}
