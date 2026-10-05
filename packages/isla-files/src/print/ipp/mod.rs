//! A small IPP codec (RFC 8010): enough of the binary encoding to talk to
//! CUPS. Requests are built with `Message::request` plus `Attr` helpers;
//! responses decode into groups of attributes. Collections are recognized
//! and skipped, since nothing here needs their members.

mod attrs;
mod decode;
mod encode;
#[cfg(test)]
mod tests;

pub use attrs::{Attr, Group, Value};

// Delimiter tags.
pub const OPERATION: u8 = 0x01;
pub const JOB: u8 = 0x02;
const END: u8 = 0x03;
pub const PRINTER: u8 = 0x04;

// Value tags.
const INTEGER: u8 = 0x21;
const BOOLEAN: u8 = 0x22;
const ENUM: u8 = 0x23;
const DATE_TIME: u8 = 0x31;
const RESOLUTION: u8 = 0x32;
const RANGE: u8 = 0x33;
const BEG_COLLECTION: u8 = 0x34;
const TEXT_WITH_LANGUAGE: u8 = 0x35;
const NAME_WITH_LANGUAGE: u8 = 0x36;
const END_COLLECTION: u8 = 0x37;
pub const TEXT: u8 = 0x41;
pub const NAME: u8 = 0x42;
pub const KEYWORD: u8 = 0x44;
pub const URI: u8 = 0x45;
pub const CHARSET: u8 = 0x47;
pub const LANGUAGE: u8 = 0x48;
pub const MIME: u8 = 0x49;

// Operations.
pub const PRINT_JOB: u16 = 0x0002;
pub const CANCEL_JOB: u16 = 0x0008;
pub const GET_JOB_ATTRIBUTES: u16 = 0x0009;
pub const GET_JOBS: u16 = 0x000A;
pub const GET_PRINTER_ATTRIBUTES: u16 = 0x000B;
pub const CUPS_GET_DEFAULT: u16 = 0x4001;
pub const CUPS_GET_PRINTERS: u16 = 0x4002;

#[derive(Clone, Debug, PartialEq)]
pub struct Message {
    pub version: (u8, u8),
    /// Operation id in a request, status code in a response.
    pub code: u16,
    pub request_id: u32,
    pub groups: Vec<Group>,
    /// Document bytes after the attributes (Print-Job).
    pub data: Vec<u8>,
}

impl Message {
    /// A request with the operation attributes every request starts with
    /// (charset, language, printer-uri when given, requesting-user-name).
    pub fn request(op: u16, request_id: u32, printer_uri: Option<&str>, user: &str) -> Message {
        let mut attrs = vec![
            Attr::str("attributes-charset", CHARSET, "utf-8"),
            Attr::str("attributes-natural-language", LANGUAGE, "en"),
        ];
        if let Some(uri) = printer_uri {
            attrs.push(Attr::str("printer-uri", URI, uri));
        }
        attrs.push(Attr::str("requesting-user-name", NAME, user));
        Message {
            version: (2, 0),
            code: op,
            request_id,
            groups: vec![Group { tag: OPERATION, attrs }],
            data: Vec::new(),
        }
    }

    pub fn op_attr(&mut self, attr: Attr) {
        self.groups[0].attrs.push(attr);
    }

    /// Adds `attr` to the job attributes group, creating it if needed.
    pub fn job_attr(&mut self, attr: Attr) {
        match self.groups.iter_mut().find(|g| g.tag == JOB) {
            Some(group) => group.attrs.push(attr),
            None => self.groups.push(Group { tag: JOB, attrs: vec![attr] }),
        }
    }

    pub fn groups(&self, tag: u8) -> impl Iterator<Item = &Group> {
        self.groups.iter().filter(move |g| g.tag == tag)
    }

    pub fn group(&self, tag: u8) -> Option<&Group> {
        self.groups(tag).next()
    }

    /// Successful status codes are 0x0000..=0x00FF.
    pub fn success(&self) -> bool {
        self.code < 0x0100
    }

    pub fn status_message(&self) -> String {
        self.group(OPERATION)
            .and_then(|g| g.str("status-message"))
            .map(str::to_owned)
            .unwrap_or_else(|| status_name(self.code).to_owned())
    }
}

fn status_name(code: u16) -> &'static str {
    match code {
        0x0400 => "bad request",
        0x0401 => "forbidden",
        0x0402 => "not authenticated",
        0x0403 => "not authorized",
        0x0404 => "not possible",
        0x0405 => "timeout",
        0x0406 => "not found",
        0x0407 => "gone",
        0x0408 => "request too large",
        0x040A => "document format not supported",
        0x040B => "attributes or values not supported",
        0x0500 => "internal printer error",
        0x0501 => "operation not supported",
        0x0502 => "service unavailable",
        0x0506 => "printer busy",
        0x0507 => "job canceled",
        _ => "IPP request failed",
    }
}
