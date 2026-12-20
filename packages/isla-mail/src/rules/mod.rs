//! The notification settings (`notify`): a mode and rules, each rule a
//! Gmail search; their composition into the queries both modes run.

use serde::Deserialize;

use crate::model::category_term;

mod notify;

pub use notify::Notify;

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

/// What the settings watch, as a Gmail search.
#[derive(Debug, PartialEq)]
pub enum Watch {
    Nothing,
    Everything,
    /// One query per rule, in rule order (none empty).
    Rules(Vec<String>),
}

#[cfg(test)]
mod tests;
