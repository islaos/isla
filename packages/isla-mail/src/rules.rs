//! The notification settings (`notify`): a mode and rules, each rule a
//! Gmail search; their composition into the queries both modes run.

use serde::Deserialize;
use serde_json::Value;

use crate::model::category_term;

/// One rule: the AND of its non-empty parts.
#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Rule {
    #[serde(default)]
    pub category: String,
    #[serde(default)]
    pub from: String,
    #[serde(default)]
    pub query: String,
}

impl Rule {
    /// Its Gmail query, `category:personal from:(ana@x.example) <query>`;
    /// "" for an all-empty rule, which matches every message.
    pub fn gmail(&self) -> String {
        let mut parts: Vec<String> = Vec::new();
        let category = self.category.trim();
        if !category.is_empty() {
            parts.push(category_term(category));
        }
        let from: String = self.from.chars().filter(|c| !matches!(c, '"' | '(' | ')')).collect();
        let from = from.trim();
        if from.contains(char::is_whitespace) {
            parts.push(format!("from:(\"{from}\")"));
        } else if !from.is_empty() {
            parts.push(format!("from:({from})"));
        }
        let query = self.query.trim();
        if !query.is_empty() {
            parts.push(query.to_owned());
        }
        parts.join(" ")
    }
}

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

/// What the settings watch, as a Gmail search.
#[derive(Debug, PartialEq)]
pub enum Watch {
    Nothing,
    Everything,
    /// One query per rule, in rule order (none empty).
    Rules(Vec<String>),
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

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn rule(category: &str, from: &str, query: &str) -> Rule {
        Rule { category: category.into(), from: from.into(), query: query.into() }
    }

    #[test]
    fn a_rule_is_the_and_of_its_parts() {
        assert_eq!(rule("primary", "ana@x.example", "").gmail(), "category:personal from:(ana@x.example)");
        assert_eq!(rule("", "Ana \"Lee\"", "has:attachment").gmail(), "from:(\"Ana Lee\") has:attachment");
        assert_eq!(rule(" ", "", "").gmail(), "");
    }

    #[test]
    fn unread_query_ors_the_rules() {
        let rules = json!([{"category": "primary"}, {"from": "bo@y.example", "query": "urgent"}]);
        let notify = Notify::parse("rules", Some(&rules)).unwrap();
        assert_eq!(
            notify.unread_query().unwrap(),
            "is:unread ((category:personal) OR (from:(bo@y.example) urgent))"
        );
        assert_eq!(Notify::parse("all", None).unwrap().unread_query().unwrap(), "is:unread");
        assert_eq!(Notify::parse("off", Some(&rules)).unwrap().unread_query(), None);
        assert_eq!(Notify::parse("rules", Some(&json!([]))).unwrap().watch(), Watch::Nothing);
    }

    #[test]
    fn an_empty_rule_watches_everything() {
        let notify = Notify::parse("rules", Some(&json!([{"category": "social"}, {}]))).unwrap();
        assert_eq!(notify.watch(), Watch::Everything);
        assert_eq!(notify.verdict(|q| q.is_empty()), Some(1));
    }

    #[test]
    fn verdict_takes_the_first_matching_rule() {
        let notify = Notify::parse("rules", Some(&json!([{"category": "social"}, {"from": "x"}]))).unwrap();
        assert_eq!(notify.verdict(|q| q.starts_with("from")), Some(1));
        assert_eq!(notify.verdict(|_| false), None);
        assert_eq!(Notify::parse("all", None).unwrap().verdict(|_| false), Some(-1));
        assert!(Notify::parse("loud", None).is_err());
    }
}
