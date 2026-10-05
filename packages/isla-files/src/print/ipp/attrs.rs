//! IPP attribute values, attributes and attribute groups, with the
//! constructors requests use and the lookups replies need.

use super::KEYWORD;

#[derive(Clone, Debug, PartialEq)]
pub enum Value {
    Integer(i32),
    Boolean(bool),
    Enum(i32),
    Range(i32, i32),
    /// Cross feed, feed, units (3 dots per inch, 4 per cm).
    Resolution(i32, i32, u8),
    DateTime(Vec<u8>),
    /// Every string syntax (text, name, keyword, uri, charset, language,
    /// mimeMediaType, ...) with its value tag.
    Str(u8, String),
    /// A collection; its members are skipped.
    Collection,
    /// Out-of-band values (unsupported, unknown, no-value) and tags this
    /// codec does not interpret, with their raw bytes.
    Other(u8, Vec<u8>),
}

impl Value {
    pub fn as_str(&self) -> Option<&str> {
        match self {
            Value::Str(_, s) => Some(s),
            _ => None,
        }
    }

    pub fn as_int(&self) -> Option<i32> {
        match self {
            Value::Integer(n) | Value::Enum(n) => Some(*n),
            _ => None,
        }
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct Attr {
    pub name: String,
    /// More than one for 1setOf attributes.
    pub values: Vec<Value>,
}

impl Attr {
    pub fn new(name: &str, values: Vec<Value>) -> Attr {
        Attr { name: name.into(), values }
    }

    pub fn str(name: &str, tag: u8, value: &str) -> Attr {
        Attr::new(name, vec![Value::Str(tag, value.into())])
    }

    pub fn keywords(name: &str, values: &[&str]) -> Attr {
        Attr::new(name, values.iter().map(|v| Value::Str(KEYWORD, (*v).into())).collect())
    }

    pub fn int(name: &str, value: i32) -> Attr {
        Attr::new(name, vec![Value::Integer(value)])
    }

    pub fn enumeration(name: &str, value: i32) -> Attr {
        Attr::new(name, vec![Value::Enum(value)])
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct Group {
    pub tag: u8,
    pub attrs: Vec<Attr>,
}

impl Group {
    pub fn get(&self, name: &str) -> Option<&Attr> {
        self.attrs.iter().find(|a| a.name == name)
    }

    pub fn first(&self, name: &str) -> Option<&Value> {
        self.get(name).and_then(|a| a.values.first())
    }

    pub fn str(&self, name: &str) -> Option<&str> {
        self.first(name).and_then(Value::as_str)
    }

    pub fn int(&self, name: &str) -> Option<i32> {
        self.first(name).and_then(Value::as_int)
    }

    pub fn strs(&self, name: &str) -> Vec<String> {
        self.get(name)
            .map(|a| a.values.iter().filter_map(Value::as_str).map(str::to_owned).collect())
            .unwrap_or_default()
    }
}
