//! A small IPP codec (RFC 8010): enough of the binary encoding to talk to
//! CUPS. Requests are built with `Message::request` plus `Attr` helpers;
//! responses decode into groups of attributes. Collections are recognized
//! and skipped, since nothing here needs their members.

use anyhow::{Result, bail};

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

    pub fn encode(&self) -> Vec<u8> {
        let mut out = Vec::with_capacity(256 + self.data.len());
        out.extend_from_slice(&[self.version.0, self.version.1]);
        out.extend_from_slice(&self.code.to_be_bytes());
        out.extend_from_slice(&self.request_id.to_be_bytes());
        for group in &self.groups {
            out.push(group.tag);
            for attr in &group.attrs {
                for (i, value) in attr.values.iter().enumerate() {
                    // Additional values of a 1setOf have an empty name.
                    let name = if i == 0 { attr.name.as_bytes() } else { &[] };
                    encode_value(&mut out, name, value);
                }
            }
        }
        out.push(END);
        out.extend_from_slice(&self.data);
        out
    }

    pub fn decode(bytes: &[u8]) -> Result<Message> {
        let mut r = Cursor { bytes, pos: 0 };
        let version = (r.u8()?, r.u8()?);
        let code = r.u16()?;
        let request_id = r.u32()?;
        let mut groups: Vec<Group> = Vec::new();
        loop {
            let tag = r.u8()?;
            if tag == END {
                break;
            }
            if tag < 0x10 {
                groups.push(Group { tag, attrs: Vec::new() });
                continue;
            }
            let Some(group) = groups.last_mut() else { bail!("IPP attribute outside a group") };
            let name = r.string()?;
            let raw = r.bytes()?;
            let value = if tag == BEG_COLLECTION {
                skip_collection(&mut r)?;
                Value::Collection
            } else {
                decode_value(tag, raw)?
            };
            if name.is_empty() {
                let Some(attr) = group.attrs.last_mut() else {
                    bail!("IPP additional value without an attribute")
                };
                attr.values.push(value);
            } else {
                group.attrs.push(Attr { name, values: vec![value] });
            }
        }
        Ok(Message { version, code, request_id, groups, data: bytes[r.pos..].to_vec() })
    }
}

fn encode_value(out: &mut Vec<u8>, name: &[u8], value: &Value) {
    let mut put = |tag: u8, bytes: &[u8]| {
        out.push(tag);
        out.extend_from_slice(&(name.len() as u16).to_be_bytes());
        out.extend_from_slice(name);
        out.extend_from_slice(&(bytes.len() as u16).to_be_bytes());
        out.extend_from_slice(bytes);
    };
    match value {
        Value::Integer(n) => put(INTEGER, &n.to_be_bytes()),
        Value::Boolean(b) => put(BOOLEAN, &[*b as u8]),
        Value::Enum(n) => put(ENUM, &n.to_be_bytes()),
        Value::Range(lo, hi) => put(RANGE, &[lo.to_be_bytes(), hi.to_be_bytes()].concat()),
        Value::Resolution(x, y, units) => {
            put(RESOLUTION, &[&x.to_be_bytes()[..], &y.to_be_bytes(), &[*units]].concat())
        }
        Value::DateTime(raw) => put(DATE_TIME, raw),
        Value::Str(tag, s) => put(*tag, s.as_bytes()),
        // Requests never carry collections; an empty one keeps the stream
        // well formed.
        Value::Collection => {
            put(BEG_COLLECTION, &[]);
            out.extend_from_slice(&[END_COLLECTION, 0, 0, 0, 0]);
        }
        Value::Other(tag, raw) => put(*tag, raw),
    }
}

fn decode_value(tag: u8, raw: &[u8]) -> Result<Value> {
    let int = |raw: &[u8]| -> Result<i32> {
        match raw.try_into() {
            Ok(b) => Ok(i32::from_be_bytes(b)),
            Err(_) => bail!("IPP integer of {} bytes", raw.len()),
        }
    };
    Ok(match tag {
        INTEGER => Value::Integer(int(raw)?),
        ENUM => Value::Enum(int(raw)?),
        BOOLEAN => Value::Boolean(raw.first().copied().unwrap_or(0) != 0),
        RANGE if raw.len() == 8 => Value::Range(int(&raw[..4])?, int(&raw[4..])?),
        RESOLUTION if raw.len() == 9 => Value::Resolution(int(&raw[..4])?, int(&raw[4..8])?, raw[8]),
        DATE_TIME => Value::DateTime(raw.to_vec()),
        // Two length-prefixed strings: the language, then the text.
        TEXT_WITH_LANGUAGE | NAME_WITH_LANGUAGE => {
            let mut c = Cursor { bytes: raw, pos: 0 };
            let _language = c.bytes()?;
            let text = String::from_utf8_lossy(c.bytes()?).into_owned();
            Value::Str(if tag == TEXT_WITH_LANGUAGE { TEXT } else { NAME }, text)
        }
        0x41..=0x4F => Value::Str(tag, String::from_utf8_lossy(raw).into_owned()),
        _ => Value::Other(tag, raw.to_vec()),
    })
}

/// Skips the members of a collection after its begCollection value,
/// following nested collections until the matching endCollection.
fn skip_collection(r: &mut Cursor) -> Result<()> {
    let mut depth = 1usize;
    while depth > 0 {
        let tag = r.u8()?;
        r.bytes()?; // name
        r.bytes()?; // value
        match tag {
            BEG_COLLECTION => depth += 1,
            END_COLLECTION => depth -= 1,
            _ => {}
        }
    }
    Ok(())
}

struct Cursor<'a> {
    bytes: &'a [u8],
    pos: usize,
}

impl<'a> Cursor<'a> {
    fn take(&mut self, n: usize) -> Result<&'a [u8]> {
        if self.pos + n > self.bytes.len() {
            bail!("IPP message truncated");
        }
        let slice = &self.bytes[self.pos..self.pos + n];
        self.pos += n;
        Ok(slice)
    }

    fn u8(&mut self) -> Result<u8> {
        Ok(self.take(1)?[0])
    }

    fn u16(&mut self) -> Result<u16> {
        let b = self.take(2)?;
        Ok(u16::from_be_bytes([b[0], b[1]]))
    }

    fn u32(&mut self) -> Result<u32> {
        let b = self.take(4)?;
        Ok(u32::from_be_bytes([b[0], b[1], b[2], b[3]]))
    }

    /// A two-byte length followed by that many bytes.
    fn bytes(&mut self) -> Result<&'a [u8]> {
        let n = self.u16()? as usize;
        self.take(n)
    }

    fn string(&mut self) -> Result<String> {
        Ok(String::from_utf8_lossy(self.bytes()?).into_owned())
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

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn request_round_trip() {
        let mut req =
            Message::request(GET_PRINTER_ATTRIBUTES, 7, Some("ipp://localhost/printers/test"), "tester");
        req.op_attr(Attr::keywords(
            "requested-attributes",
            &["copies-supported", "media-supported", "sides-supported"],
        ));
        req.job_attr(Attr::int("copies", 2));
        req.job_attr(Attr::new("page-ranges", vec![Value::Range(1, 3), Value::Range(5, 5)]));
        req.job_attr(Attr::enumeration("print-quality", 5));
        req.job_attr(Attr::new("flag", vec![Value::Boolean(true)]));
        req.job_attr(Attr::new("res", vec![Value::Resolution(600, 300, 3)]));
        req.data = b"%PDF-1.4".to_vec();
        let bytes = req.encode();
        assert_eq!(&bytes[..8], &[2, 0, 0x00, 0x0B, 0, 0, 0, 7]);
        // The first attribute is attributes-charset right after the group tag.
        assert_eq!(bytes[8], OPERATION);
        assert_eq!(bytes[9], CHARSET);
        let back = Message::decode(&bytes).unwrap();
        assert_eq!(back, req);
        let op = back.group(OPERATION).unwrap();
        assert_eq!(op.strs("requested-attributes").len(), 3);
        assert_eq!(op.str("printer-uri"), Some("ipp://localhost/printers/test"));
    }

    /// Appends one attribute value the way a server would write it.
    fn raw(out: &mut Vec<u8>, tag: u8, name: &str, value: &[u8]) {
        out.push(tag);
        out.extend_from_slice(&(name.len() as u16).to_be_bytes());
        out.extend_from_slice(name.as_bytes());
        out.extend_from_slice(&(value.len() as u16).to_be_bytes());
        out.extend_from_slice(value);
    }

    #[test]
    fn decodes_canned_response() {
        let mut b = vec![1, 1, 0x00, 0x00, 0, 0, 0, 7];
        b.push(OPERATION);
        raw(&mut b, CHARSET, "attributes-charset", b"utf-8");
        raw(&mut b, LANGUAGE, "attributes-natural-language", b"en");
        b.push(PRINTER);
        raw(&mut b, KEYWORD, "sides-supported", b"one-sided");
        raw(&mut b, KEYWORD, "", b"two-sided-long-edge");
        raw(&mut b, KEYWORD, "", b"two-sided-short-edge");
        raw(&mut b, RANGE, "copies-supported", &[0, 0, 0, 1, 0, 0, 0, 99]);
        // media-col-default: a collection with a nested collection.
        raw(&mut b, BEG_COLLECTION, "media-col-default", b"");
        raw(&mut b, 0x4A, "", b"media-size");
        raw(&mut b, BEG_COLLECTION, "", b"");
        raw(&mut b, 0x4A, "", b"x-dimension");
        raw(&mut b, INTEGER, "", &21000i32.to_be_bytes());
        raw(&mut b, END_COLLECTION, "", b"");
        raw(&mut b, 0x4A, "", b"media-source");
        raw(&mut b, KEYWORD, "", b"main");
        raw(&mut b, END_COLLECTION, "", b"");
        raw(&mut b, ENUM, "printer-state", &3i32.to_be_bytes());
        raw(&mut b, BOOLEAN, "printer-is-accepting-jobs", &[1]);
        raw(&mut b, 0x13, "printer-info", b"");
        let mut twl = Vec::new();
        twl.extend_from_slice(&2u16.to_be_bytes());
        twl.extend_from_slice(b"en");
        twl.extend_from_slice(&4u16.to_be_bytes());
        twl.extend_from_slice(b"Desk");
        raw(&mut b, TEXT_WITH_LANGUAGE, "printer-location", &twl);
        b.push(END);

        let msg = Message::decode(&b).unwrap();
        assert!(msg.success());
        assert_eq!(msg.version, (1, 1));
        assert_eq!(msg.request_id, 7);
        let p = msg.group(PRINTER).unwrap();
        assert_eq!(p.strs("sides-supported"), ["one-sided", "two-sided-long-edge", "two-sided-short-edge"]);
        assert_eq!(p.first("copies-supported"), Some(&Value::Range(1, 99)));
        assert_eq!(p.first("media-col-default"), Some(&Value::Collection));
        assert_eq!(p.int("printer-state"), Some(3));
        assert_eq!(p.first("printer-is-accepting-jobs"), Some(&Value::Boolean(true)));
        assert_eq!(p.first("printer-info"), Some(&Value::Other(0x13, vec![])));
        assert_eq!(p.str("printer-location"), Some("Desk"));
        assert!(msg.data.is_empty());
    }

    #[test]
    fn truncated_is_an_error() {
        let bytes = Message::request(GET_JOBS, 1, None, "tester").encode();
        assert!(Message::decode(&bytes[..bytes.len() - 3]).is_err());
    }
}
