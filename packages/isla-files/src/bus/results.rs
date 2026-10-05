//! The portal's results for a finished pick: the chosen URIs (unique names
//! for SaveFiles), the choices' defaults and the filter the island ended on.

use std::path::{Path, PathBuf};

use super::options::{Filter, Mode, Options, Results, byte_path};

/// The results of a pick the island answered with `paths` and `filter`
/// (an index into `filters`, -1 for none).
pub(super) fn chosen(
    mode: Mode,
    paths: &[PathBuf],
    filter: i64,
    filters: &[Filter],
    options: &Options,
) -> Results {
    let current_filter = usize::try_from(filter).ok().and_then(|i| filters.get(i).cloned());
    // Choices are not shown; their defaults stand.
    let choices = options
        .choices
        .as_ref()
        .map(|list| list.iter().map(|(id, _, _, initial)| (id.clone(), initial.clone())).collect());
    Results { uris: Some(result_uris(mode, paths, options)), choices, current_filter }
}

/// The URIs a pick answers with. SaveFiles gets the chosen folder and
/// makes each name unique in it, as the portal allows.
fn result_uris(mode: Mode, paths: &[PathBuf], options: &Options) -> Vec<String> {
    if mode != Mode::SaveFiles {
        return paths.iter().map(|p| crate::thumbs::uri_for(p)).collect();
    }
    let folder = &paths[0];
    let mut taken: Vec<PathBuf> = Vec::new();
    let mut uris = Vec::new();
    for bytes in options.files.iter().flatten() {
        let name = byte_path(&Some(bytes.clone()));
        let name = Path::new(&name).file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or(name);
        let mut target = folder.join(&name);
        let mut step = 1;
        while target.symlink_metadata().is_ok() || taken.contains(&target) {
            target = folder.join(crate::fs::names::keep_both_name(&name, false, step));
            step += 1;
        }
        uris.push(crate::thumbs::uri_for(&target));
        taken.push(target);
    }
    uris
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::bus::uri::uri_to_path;

    #[test]
    fn save_files_get_unique_names() {
        let dir = tempfile::tempdir().unwrap();
        std::fs::write(dir.path().join("a.txt"), "").unwrap();
        let options = Options {
            files: Some(vec![b"a.txt\0".to_vec(), b"b.txt\0".to_vec(), b"b.txt\0".to_vec()]),
            ..Default::default()
        };
        let uris = result_uris(Mode::SaveFiles, &[dir.path().to_path_buf()], &options);
        let names: Vec<String> = uris
            .iter()
            .map(|u| Path::new(&uri_to_path(u).unwrap()).file_name().unwrap().to_string_lossy().into())
            .collect();
        assert_eq!(names, ["a (2).txt", "b.txt", "b (2).txt"]);
    }
}
