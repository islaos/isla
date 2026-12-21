//! The settings, `$XDG_STATE_HOME/isla/idle.json` (the Settings app writes
//! it, shell/services/power/IdleSettings.qml reads it the same way):
//! `{"lockAfter": 600, "monitorsOffAfter": 300, "lockBeforeSleep": true,
//! "appsKeepAwake": true}`. The times are whole seconds from 0 to 86400, 0
//! for never; a missing file or key, or any other value, keeps its default
//! (600.0 and 6E2 read as 600). The two switches are on unless they are
//! exactly `false`.

use std::path::PathBuf;

use serde_json::Value;

const DAY: f64 = 86400.0;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Settings {
    pub lock_after: u32,
    pub monitors_off_after: u32,
    pub lock_before_sleep: bool,
    pub apps_keep_awake: bool,
}

impl Default for Settings {
    fn default() -> Settings {
        Settings { lock_after: 600, monitors_off_after: 300, lock_before_sleep: true, apps_keep_awake: true }
    }
}

fn seconds(root: &Value, key: &str, default: u32) -> u32 {
    match root.get(key).and_then(Value::as_f64) {
        Some(n) if (0.0..=DAY).contains(&n) && n.fract() == 0.0 => n as u32,
        _ => default,
    }
}

fn switch(root: &Value, key: &str) -> bool {
    root.get(key) != Some(&Value::Bool(false))
}

impl Settings {
    /// Anything that is not a JSON object keeps every default.
    pub fn parse(text: &str) -> Settings {
        let Ok(root) = serde_json::from_str::<Value>(text) else { return Settings::default() };
        let d = Settings::default();
        Settings {
            lock_after: seconds(&root, "lockAfter", d.lock_after),
            monitors_off_after: seconds(&root, "monitorsOffAfter", d.monitors_off_after),
            lock_before_sleep: switch(&root, "lockBeforeSleep"),
            apps_keep_awake: switch(&root, "appsKeepAwake"),
        }
    }

    pub fn load() -> Settings {
        std::fs::read_to_string(path()).map(|text| Settings::parse(&text)).unwrap_or_default()
    }
}

fn path() -> PathBuf {
    let state = std::env::var_os("XDG_STATE_HOME").filter(|v| !v.is_empty()).map(PathBuf::from);
    let home = || PathBuf::from(std::env::var_os("HOME").unwrap_or_default()).join(".local/state");
    state.unwrap_or_else(home).join("isla/idle.json")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn defaults_without_a_file_or_with_junk() {
        let d = Settings::default();
        assert_eq!((d.lock_after, d.monitors_off_after), (600, 300));
        for text in ["", "nope", "[1]", "null", "7", "{}"] {
            assert_eq!(Settings::parse(text), d, "{text}");
        }
    }

    #[test]
    fn reads_whole_seconds() {
        let s = Settings::parse(r#"{"lockAfter": 6E2, "monitorsOffAfter": 0}"#);
        assert_eq!((s.lock_after, s.monitors_off_after), (600, 0));
        assert_eq!(Settings::parse(r#"{"lockAfter": 86400}"#).lock_after, 86400);
        assert_eq!(Settings::parse(r#"{"lockAfter": 600.0}"#).lock_after, 600);
    }

    #[test]
    fn keeps_the_default_for_a_bad_value() {
        for v in ["-1", "86401", "1.5", "\"60\"", "true", "null", "[]"] {
            let s = Settings::parse(&format!(r#"{{"lockAfter": {v}, "monitorsOffAfter": {v}}}"#));
            assert_eq!((s.lock_after, s.monitors_off_after), (600, 300), "{v}");
        }
    }

    #[test]
    fn switches_are_on_unless_exactly_false() {
        assert!(Settings::parse(r#"{"lockBeforeSleep": 0, "appsKeepAwake": "false"}"#).lock_before_sleep);
        let off = Settings::parse(r#"{"lockBeforeSleep": false, "appsKeepAwake": false}"#);
        assert!(!off.lock_before_sleep && !off.apps_keep_awake);
        assert!(Settings::parse(r#"{"appsKeepAwake": null}"#).apps_keep_awake);
    }
}
