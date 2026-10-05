//! Unit tests for open with: Exec field codes, desktop entries,
//! `mimeapps.list` lookup and the MIME chain.

use std::collections::HashMap;
use std::path::{Path, PathBuf};

use super::desktop::{App, parse_desktop};
use super::exec::{expand_exec, split_exec};
use super::mimeapps::{Associations, mime_chain, parse_mimeapps};

#[test]
fn exec_field_codes() {
    let files = vec![PathBuf::from("/tmp/a b.png"), PathBuf::from("/tmp/c.png")];
    assert_eq!(
        expand_exec("loupe %U", &files).unwrap(),
        vec![vec!["loupe", "file:///tmp/a%20b.png", "file:///tmp/c.png"]]
    );
    assert_eq!(
        expand_exec("gimp-2.10 %f", &files).unwrap(),
        vec![vec!["gimp-2.10", "/tmp/a b.png"], vec!["gimp-2.10", "/tmp/c.png"]]
    );
    assert_eq!(
        expand_exec("\"/opt/my app/run\" --name=\"x \\\"y\\\"\" %F %i %c", &files).unwrap(),
        vec![vec!["/opt/my app/run", "--name=x \"y\"", "/tmp/a b.png", "/tmp/c.png"]]
    );
    assert_eq!(
        expand_exec("app --file=%f 100%%", &files[..1]).unwrap(),
        vec![vec!["app", "--file=/tmp/a b.png", "100%"]]
    );
    assert_eq!(expand_exec("app %u", &[]).unwrap(), vec![vec!["app"]]);
    assert_eq!(expand_exec("app", &files).unwrap(), vec![vec!["app"]]);
    assert!(split_exec("app \"open").is_err());
    // Desktop-entry level escapes come first.
    let app = parse_desktop("[Desktop Entry]\nType=Application\nName=A\nExec=a\\sb %F\n").unwrap();
    assert_eq!(app.exec, "a b %F");
}

#[test]
fn desktop_entries() {
    let text = "[Desktop Entry]\nType=Application\nName=Viewer\nName[de]=Betrachter\nIcon=viewer\n\
                Exec=viewer %U\nMimeType=image/png;image/jpeg;\nNoDisplay=true\n\n[Desktop Action new]\nName=Other\n";
    let app = parse_desktop(text).unwrap();
    assert_eq!(app.name, "Viewer");
    assert_eq!(app.mime, vec!["image/png", "image/jpeg"]);
    assert!(app.no_display);
    assert!(parse_desktop("[Desktop Entry]\nType=Link\nExec=x\n").is_none());
}

#[test]
fn mimeapps_lookup() {
    let user = "[Default Applications]\nimage/png=missing.desktop;viewer.desktop;\n\
                [Added Associations]\nimage/png=editor.desktop;\n\
                [Removed Associations]\nimage/png=paint.desktop;\n";
    let system = "[Default Applications]\nimage/png=paint.desktop\ntext/plain=editor.desktop\n";
    let cache = "[MIME Cache]\nimage/png=paint.desktop;other.desktop;\n";
    let parsed = parse_mimeapps(user);
    assert_eq!(parsed.defaults["image/png"], vec!["missing.desktop", "viewer.desktop"]);
    assert_eq!(parsed.removed["image/png"], vec!["paint.desktop"]);

    let mut apps = HashMap::new();
    for id in ["viewer.desktop", "editor.desktop", "paint.desktop", "other.desktop", "late.desktop"] {
        let mime = if id == "late.desktop" { vec!["image/png".to_owned()] } else { vec![] };
        apps.insert(id.to_owned(), App { mime, ..App::default() });
    }
    let order: Vec<String> = ["late.desktop"].iter().map(|s| s.to_string()).collect();
    let assoc = Associations::from_texts(&[user, system], &[cache]);
    assert_eq!(assoc.default_for("image/png", &apps).as_deref(), Some("viewer.desktop"));
    assert_eq!(assoc.default_for("text/plain", &apps).as_deref(), Some("editor.desktop"));
    assert_eq!(
        assoc.associated("image/png", &apps, &order),
        vec!["editor.desktop", "other.desktop", "late.desktop"]
    );

    // No default anywhere: the first association.
    let assoc = Associations::from_texts(&[], &[cache]);
    assert_eq!(assoc.default_for("image/png", &apps).as_deref(), Some("paint.desktop"));
}

#[test]
fn text_falls_back_to_plain() {
    let (mime, chain) = mime_chain(Path::new("/nonexistent/main.rs"));
    assert_eq!(mime, "text/rust");
    assert_eq!(chain, vec!["text/rust", "text/plain"]);
    let (_, chain) = mime_chain(Path::new("/nonexistent/a.png"));
    assert_eq!(chain, vec!["image/png"]);
}
