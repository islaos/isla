//! The notification settings: the mode and rules, and the queries they compose.

use serde_json::Value;

use super::{Rule, Watch};

/// `off` (nothing notifies), `rules` (any rule matching) or `all`.
#[derive(Clone, Debug, PartialEq)]
pub struct Notify {
    pub mode: String,
    pub rules: Vec<Rule>,
}

impl Default for Notify {
    /// Nothing notifies until the island says what should.
    fn default() -> Self {
        Notify { mode: "off".into(), rules: Vec::new() }
    }
}

impl Notify {
    pub fn parse(mode: &str, rules: Option<&Value>) -> Result<Notify, String> {
        if !matches!(mode, "off" | "rules" | "all") {
            return Err(format!("unknown mode `{mode}`"));
        }
        let rules: Vec<Rule> = match rules {
            Some(value) => serde_json::from_value(value.clone()).map_err(|e| format!("rules: {e}"))?,
            None => Vec::new(),
        };
        Ok(Notify { mode: mode.into(), rules })
    }

    pub fn watch(&self) -> Watch {
        match self.mode.as_str() {
            "all" => Watch::Everything,
            "rules" => {
                let queries: Vec<String> = self.rules.iter().map(Rule::gmail).collect();
                if queries.iter().any(String::is_empty) {
                    Watch::Everything
                } else if queries.is_empty() {
                    Watch::Nothing
                } else {
                    Watch::Rules(queries)
                }
            }
            _ => Watch::Nothing,
        }
    }

    /// The rule index a new message notifies with: -1 for mode `all`, the
    /// first rule `matches` says it passes, or None.
    pub fn verdict(&self, mut matches: impl FnMut(&str) -> bool) -> Option<i64> {
        match self.mode.as_str() {
            "all" => Some(-1),
            "rules" => self.rules.iter().position(|r| matches(&r.gmail())).map(|i| i as i64),
            _ => None,
        }
    }

    /// The Gmail search of the unread inbox messages the settings watch;
    /// None when nothing is watched.
    pub fn unread_query(&self) -> Option<String> {
        match self.watch() {
            Watch::Nothing => None,
            Watch::Everything => Some("is:unread".into()),
            Watch::Rules(queries) => {
                let any: Vec<String> = queries.iter().map(|q| format!("({q})")).collect();
                Some(format!("is:unread ({})", any.join(" OR ")))
            }
        }
    }
}
