//! The Steam libraries from `<root>/steamapps/libraryfolders.vdf`, in the
//! modern form (`"0" { "path" ... "apps" { "431960" ... } }`) and the old
//! one (`"1" "/path"`, the root itself implied), each with whether it holds
//! Wallpaper Engine.

use std::io::Read;
use std::path::Path;

use super::vdf::{self, Node};

pub const APPID: &str = "431960";

#[derive(Debug, PartialEq)]
pub struct Library {
    pub path: String,
    /// Its `apps` lists 431960 (old form: its appmanifest exists).
    pub we: bool,
}

/// The libraries, or None when the vdf is missing, too large or malformed.
pub fn libraries(root: &Path) -> Option<Vec<Library>> {
    let file = std::fs::File::open(root.join("steamapps/libraryfolders.vdf")).ok()?;
    let mut text = Vec::new();
    file.take(vdf::MAX_SIZE as u64 + 1).read_to_end(&mut text).ok()?;
    let doc = vdf::parse(&text)?;
    let manifest = |path: &str| {
        let manifest = Path::new(path).join(format!("steamapps/appmanifest_{APPID}.acf"));
        crate::sandbox::path_allowed(&manifest) && manifest.is_file()
    };
    from_doc(&doc, root.to_str()?, manifest)
}

/// A library path: absolute, without `.` or `..` parts.
fn valid(path: &str) -> bool {
    path.starts_with('/') && !path.split('/').any(|part| part == "." || part == "..")
}

/// The libraries a parsed vdf lists; `manifest` tells (for the old form)
/// whether a library holds Wallpaper Engine's appmanifest.
pub fn from_doc(doc: &[(String, Node)], root: &str, manifest: impl Fn(&str) -> bool) -> Option<Vec<Library>> {
    let Some(Node::Map(folders)) = vdf::get(doc, "libraryfolders") else { return None };
    let mut out: Vec<Library> = Vec::new();
    let mut old = false;
    for (key, node) in folders {
        if key.is_empty() || !key.bytes().all(|b| b.is_ascii_digit()) {
            continue;
        }
        let library = match node {
            Node::Str(path) => {
                old = true;
                Library { path: path.clone(), we: manifest(path) }
            }
            Node::Map(fields) => {
                let Some(Node::Str(path)) = vdf::get(fields, "path") else { continue };
                let we = matches!(vdf::get(fields, "apps"), Some(Node::Map(apps)) if vdf::get(apps, APPID).is_some());
                Library { path: path.clone(), we }
            }
        };
        if valid(&library.path) && !out.iter().any(|seen| seen.path == library.path) {
            out.push(library);
        }
    }
    if old && valid(root) && !out.iter().any(|seen| seen.path == root) {
        out.insert(0, Library { path: root.to_string(), we: manifest(root) });
    }
    Some(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    const MODERN: &str = r#""libraryfolders"
{
	"0"
	{
		"path"		"/home/u/.local/share/Steam"
		"label"		""
		"contentid"		"123"
		"totalsize"		"0"
		"apps"
		{
			"730"		"1000"
		}
	}
	"1"
	{
		"path"		"/run/media/u/Disk/SteamLibrary"
		"apps"
		{
			"431960"		"2000"
			"730"		"3000"
		}
	}
	"2" { "path" "relative/lib" }
	"3" { "path" "/a/../etc" }
	"4" { "path" "/run/media/u/Disk/SteamLibrary" }
	"5" { "label" "no path" }
}
"#;

    fn libs(text: &str, manifest: impl Fn(&str) -> bool) -> Option<Vec<Library>> {
        from_doc(&vdf::parse(text.as_bytes())?, "/home/u/.local/share/Steam", manifest)
    }

    #[test]
    fn reads_the_modern_form() {
        let got = libs(MODERN, |_| true).unwrap();
        assert_eq!(
            got,
            [
                Library { path: "/home/u/.local/share/Steam".into(), we: false },
                Library { path: "/run/media/u/Disk/SteamLibrary".into(), we: true },
            ]
        );
    }

    #[test]
    fn reads_the_old_form() {
        let old = "\"LibraryFolders\"\n{\n\t\"TimeNextStatsReport\"\t\"1\"\n\t\"ContentStatsID\"\t\"-1\"\n\
                   \t\"1\"\t\"/mnt/games/SteamLibrary\"\n\t\"2\"\t\"/mnt/./x\"\n}\n";
        let got = libs(old, |path| path.starts_with("/mnt")).unwrap();
        assert_eq!(
            got,
            [
                Library { path: "/home/u/.local/share/Steam".into(), we: false },
                Library { path: "/mnt/games/SteamLibrary".into(), we: true },
            ]
        );
    }

    #[test]
    fn no_folders_is_no_steam() {
        assert_eq!(libs("\"other\" { }", |_| true), None);
        assert_eq!(libs("\"libraryfolders\" \"x\"", |_| true), None);
        assert_eq!(libs("\"libraryfolders\" {", |_| true), None);
        assert_eq!(libs("\"libraryfolders\" { }", |_| true), Some(vec![]));
    }
}
