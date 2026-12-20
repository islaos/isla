//! Reading one bounded line from a connection.

use std::io::{self, BufRead, ErrorKind};

/// One line into `line`, without its newline: Some(true); Some(false)
/// when it was longer than `cap` (the rest skipped up to the newline);
/// None at the end.
pub fn read_line<R: BufRead>(reader: &mut R, line: &mut Vec<u8>, cap: usize) -> io::Result<Option<bool>> {
    line.clear();
    let mut fits = true;
    loop {
        let buf = match reader.fill_buf() {
            Ok(buf) => buf,
            Err(error) if error.kind() == ErrorKind::Interrupted => continue,
            Err(error) => return Err(error),
        };
        if buf.is_empty() {
            return Ok((!line.is_empty() || !fits).then_some(fits));
        }
        let newline = buf.iter().position(|&byte| byte == b'\n');
        let chunk = &buf[..newline.unwrap_or(buf.len())];
        if fits && line.len() + chunk.len() <= cap {
            line.extend_from_slice(chunk);
        } else {
            fits = false;
            line.clear();
        }
        let used = newline.map_or(buf.len(), |at| at + 1);
        reader.consume(used);
        if newline.is_some() {
            return Ok(Some(fits));
        }
    }
}
