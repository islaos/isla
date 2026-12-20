// This machine's name and new backup ids.

use super::*;

/// This machine's name.
pub fn hostname() -> String {
    let mut buf = [0u8; 256];
    // SAFETY: gethostname writes at most `len` bytes into the buffer.
    let ok = unsafe { libc::gethostname(buf.as_mut_ptr().cast(), buf.len()) } == 0;
    let end = buf.iter().position(|&b| b == 0).unwrap_or(buf.len());
    let name = if ok { String::from_utf8_lossy(&buf[..end]).trim().to_owned() } else { String::new() };
    if name.is_empty() { "computer".into() } else { name }
}

/// A new id, four lower case letters and digits, unused in `config`.
pub fn new_id(config: &Config) -> String {
    const DIGITS: &[u8] = b"0123456789abcdefghijklmnopqrstuvwxyz";
    loop {
        let mut hasher = RandomState::new().build_hasher();
        hasher.write_u128(
            std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default().as_nanos(),
        );
        let mut n = hasher.finish();
        let id: String = (0..4)
            .map(|_| {
                let digit = DIGITS[(n % 36) as usize] as char;
                n /= 36;
                digit
            })
            .collect();
        if config.backup(&id).is_err() {
            return id;
        }
    }
}
