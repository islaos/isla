// Where a backup goes in Drive: default and unique destinations, overlap checks.

use super::*;

/// Where `backup` goes in Drive: its repository for a packed one, else
/// its destination, or the default one when it has none.
pub(super) fn place(backup: &Backup, scope: &Scope, others: &[&Backup]) -> Result<String> {
    if backup.mode == Mode::Packed {
        if !scope.packed {
            bail!("{NO_PASSWORD}");
        }
        check_free(REPOSITORY_DIR, Mode::Packed, others)?;
        return Ok(REPOSITORY_DIR.into());
    }
    let dest = DrivePath::parse(&format!("drive:{}/{}", backup.remote, backup.dest))?.path;
    if dest.is_empty() {
        return unique_dest(Path::new(&backup.source), scope.host, others);
    }
    check_free(&dest, backup.mode, others)?;
    Ok(dest)
}

/// `Backup/<hostname>/<folder name>`.
pub fn default_dest(source: &Path, host: &str) -> String {
    let name = source.file_name().and_then(|n| n.to_str()).unwrap_or("Root");
    format!("Backup/{host}/{name}")
}

/// The default destination, with " 2", " 3" when another backup of the
/// account uses it.
pub(super) fn unique_dest(source: &Path, host: &str, others: &[&Backup]) -> Result<String> {
    let base = default_dest(source, host);
    let mut candidates = std::iter::once(base.clone()).chain((2..100).map(|n| format!("{base} {n}")));
    if let Some(dest) = candidates.find(|dest| check_free(dest, Mode::Copy, others).is_ok()) {
        return Ok(dest);
    }
    check_free(&base, Mode::Copy, others)?;
    Ok(base)
}

/// Fails when `dest`, for a backup in `mode`, overlaps a folder of
/// another backup of the account, when a Copy or Mirror goes into the
/// packed repository's folder, or when a Mirror holds it (its sync would
/// move the repository into `Older versions`).
pub(super) fn check_free(dest: &str, mode: Mode, others: &[&Backup]) -> Result<()> {
    let clash = match mode {
        Mode::Packed => false,
        Mode::Copy => within(dest, REPOSITORY_DIR),
        Mode::Mirror => nested(dest, REPOSITORY_DIR),
    };
    if clash {
        bail!("Drive folder {REPOSITORY_DIR} holds the packed backups");
    }
    match overlapping(dest, mode, others) {
        Some(other) => bail!("Drive folder overlaps the backup of {}", other.source),
        None => Ok(()),
    }
}

/// The backup among `others` (of the same account) whose destination or
/// `Older versions` folder is, holds or sits inside `dest`, or sits
/// inside `dest`'s `Older versions`. Packed backups have no `Older
/// versions` and never overlap each other.
pub(super) fn overlapping<'a>(dest: &str, mode: Mode, others: &[&'a Backup]) -> Option<&'a Backup> {
    let packed = |m: Mode| m == Mode::Packed;
    let mine = (!packed(mode)).then(|| older(dest));
    others.iter().copied().filter(|b| !(packed(mode) && packed(b.mode))).find(|b| {
        nested(dest, &b.dest)
            || (!packed(b.mode) && nested(dest, &older(&b.dest)))
            || mine.as_deref().is_some_and(|mine| nested(mine, &b.dest))
    })
}

/// Whether `a` is, or is inside, `b`.
pub(super) fn within(a: &str, b: &str) -> bool {
    b.is_empty() || a.strip_prefix(b).is_some_and(|rest| rest.is_empty() || rest.starts_with('/'))
}

/// Whether one of two Drive folders is, or is inside, the other.
pub(super) fn nested(a: &str, b: &str) -> bool {
    within(a, b) || within(b, a)
}

/// The `Older versions` folder beside destination `dest`.
pub(super) fn older(dest: &str) -> String {
    DrivePath::new("", dest).parent().join("Older versions").path
}
