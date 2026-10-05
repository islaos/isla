//! Encoding an IPP message into its binary form (RFC 8010).

use super::{
    BEG_COLLECTION, BOOLEAN, DATE_TIME, END, END_COLLECTION, ENUM, INTEGER, Message, RANGE, RESOLUTION, Value,
};

impl Message {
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
