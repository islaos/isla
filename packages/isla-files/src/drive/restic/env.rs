// The environment restic runs in: password file, availability, PATH.

use super::*;

/// The password file, when `ISLA_RESTIC_PASSWORD_FILE` names one that is
/// not empty.
pub fn password_file() -> Option<PathBuf> {
    let file = PathBuf::from(std::env::var_os("ISLA_RESTIC_PASSWORD_FILE").filter(|f| !f.is_empty())?);
    std::fs::metadata(&file).is_ok_and(|meta| meta.is_file() && meta.len() > 0).then_some(file)
}

/// Whether packed backups can be made (`driveBackups`' `packed`).
pub fn available() -> bool {
    password_file().is_some()
}

/// PATH with the setuid wrappers first.
pub fn wrapped_path() -> OsString {
    let mut path = OsString::from(WRAPPERS);
    if let Some(rest) = std::env::var_os("PATH").filter(|p| !p.is_empty()) {
        path.push(":");
        path.push(rest);
    }
    path
}
