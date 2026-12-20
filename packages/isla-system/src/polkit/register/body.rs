//! The bodies polkitd's `Authority` methods take, with the signatures its
//! GDBus checks.

use std::collections::HashMap;

use zbus::names::{BusName, WellKnownName};
use zbus::zvariant::Value;

use crate::polkit::{AGENT_PATH, POLKIT};

type Subject<'a> = (&'static str, HashMap<&'static str, Value<'a>>);

/// polkit's unix-session subject.
fn subject(session: &str) -> Subject<'_> {
    ("unix-session", HashMap::from([("session-id", Value::from(session))]))
}

/// `RegisterAuthenticationAgent(subject, locale, object_path)`: polkitd
/// declares the path a string (`(sa{sv})ss`), and GDBus refuses an `o`.
/// The C locale: polkitd's messages in English, as the island is.
pub(super) fn register_body(session: &str) -> (Subject<'_>, &'static str, &'static str) {
    (subject(session), "C", AGENT_PATH)
}

/// `UnregisterAuthenticationAgent(subject, object_path)`: `(sa{sv})s`.
pub(super) fn unregister_body(session: &str) -> (Subject<'_>, &'static str) {
    (subject(session), AGENT_PATH)
}

pub(super) fn polkit_name() -> BusName<'static> {
    WellKnownName::from_static_str_unchecked(POLKIT).into()
}

#[cfg(test)]
mod tests {
    use zbus::Message;

    use super::*;
    use crate::polkit::{AUTHORITY, AUTHORITY_PATH};

    fn call(method: &str) -> zbus::message::Builder<'_> {
        Message::method_call(AUTHORITY_PATH, method).unwrap().interface(AUTHORITY).unwrap()
    }

    /// The body's signature as the header carries it on the wire (no outer
    /// parentheses): what polkitd's GDBus checks.
    #[test]
    fn the_calls_carry_polkits_own_signatures() {
        let register = call("RegisterAuthenticationAgent").build(&register_body("3")).unwrap();
        assert_eq!(register.header().signature().to_string_no_parens(), "(sa{sv})ss");
        let unregister = call("UnregisterAuthenticationAgent").build(&unregister_body("3")).unwrap();
        assert_eq!(unregister.header().signature().to_string_no_parens(), "(sa{sv})s");
    }
}
