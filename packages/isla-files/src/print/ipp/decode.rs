//! Decoding a binary IPP message (RFC 8010) into groups of attributes;
//! collections are recognized and skipped.

use anyhow::{Result, bail};

use super::{
    Attr, BEG_COLLECTION, BOOLEAN, DATE_TIME, END, END_COLLECTION, ENUM, Group, INTEGER, Message, NAME,
    NAME_WITH_LANGUAGE, RANGE, RESOLUTION, TEXT, TEXT_WITH_LANGUAGE, Value,
};

impl Message {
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
