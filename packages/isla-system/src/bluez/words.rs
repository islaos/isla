//! What the island is told and what it may answer: a device's name cut to
//! a bounded length, a profile's plain name, and the shape of a PIN or passkey.

/// A name is cut to this many characters before it leaves the helper, so
/// the event stays bounded. The island makes it safe to show.
const NAME_MAX: usize = 128;

pub fn bounded(raw: &str) -> String {
    raw.chars().take(NAME_MAX).collect()
}

/// What a device asks to use, from its profile's UUID, in the words of
/// "It asks to use {service}."
pub fn service_name(uuid: &str) -> &'static str {
    let short = uuid.get(4..8).unwrap_or("").to_ascii_lowercase();
    let base = uuid.len() == 36 && uuid.to_ascii_lowercase().ends_with("-0000-1000-8000-00805f9b34fb");
    if !base {
        return "a Bluetooth service";
    }
    match short.as_str() {
        "110a" | "110b" | "110d" => "audio",
        "1108" | "1112" | "111e" | "111f" => "calls",
        "110c" | "110e" | "110f" => "media controls",
        "1124" | "1812" => "keyboard and mouse input",
        "1105" | "1106" => "file transfer",
        "112f" | "1130" => "your contacts",
        "1132" | "1133" | "1134" => "your messages",
        "1115" | "1116" | "1117" => "network sharing",
        _ => "a Bluetooth service",
    }
}

/// A PIN as BlueZ takes it: 1 to 16 letters or digits.
pub fn valid_pin(pin: &str) -> bool {
    (1..=16).contains(&pin.len()) && pin.chars().all(|c| c.is_ascii_alphanumeric())
}

/// A passkey: 1 to 6 digits, 0 to 999999.
pub fn passkey(text: &str) -> Option<u32> {
    if text.is_empty() || text.len() > 6 || !text.chars().all(|c| c.is_ascii_digit()) {
        return None;
    }
    text.parse().ok()
}

/// A passkey as both sides show it: always 6 digits.
pub fn show_passkey(passkey: u32) -> String {
    format!("{:06}", passkey % 1_000_000)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names_are_bounded() {
        assert_eq!(bounded("Pixel 9"), "Pixel 9");
        assert_eq!(bounded(&"\u{e9}".repeat(300)).chars().count(), NAME_MAX);
    }

    #[test]
    fn known_profiles_have_plain_names() {
        assert_eq!(service_name("0000110B-0000-1000-8000-00805F9B34FB"), "audio");
        assert_eq!(service_name("00001124-0000-1000-8000-00805f9b34fb"), "keyboard and mouse input");
        assert_eq!(service_name("0000abcd-0000-1000-8000-00805f9b34fb"), "a Bluetooth service");
        assert_eq!(service_name("6e400001-b5a3-f393-e0a9-e50e24dcca9e"), "a Bluetooth service");
        assert_eq!(service_name("110b"), "a Bluetooth service");
    }

    #[test]
    fn pins_and_passkeys_have_their_shapes() {
        assert!(valid_pin("0000"));
        assert!(valid_pin("a1B2"));
        assert!(!valid_pin(""));
        assert!(!valid_pin("12 34"));
        assert!(!valid_pin(&"1".repeat(17)));
        assert_eq!(passkey("012345"), Some(12345));
        assert_eq!(passkey("999999"), Some(999_999));
        assert_eq!(passkey("1234567"), None);
        assert_eq!(passkey("12a4"), None);
        assert_eq!(passkey(""), None);
        assert_eq!(show_passkey(4821), "004821");
    }
}
