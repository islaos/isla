//! The fixture tree: a Wallpaper Engine library with one item per case.

use std::os::unix::fs::symlink;

use super::{C, Tree, fifo, video};

/// The fixture: a WE library with one item per case, and an unmounted one.
pub(super) fn fixture(tree: &Tree) {
    let vdf = format!(
        "\"libraryfolders\" {{ \"0\" {{ \"path\" \"{0}/lib\" \"apps\" {{ \"431960\" \"1\" }} }}\n\
         \"1\" {{ \"path\" \"{0}/gone\" \"apps\" {{ \"730\" \"1\" }} }} }}",
        tree.0.display()
    );
    tree.write("root/steamapps/libraryfolders.vdf", vdf.as_bytes());
    let title = r#"{"type":"video","file":"rain.mp4","title":"Rain\u202Ey\u0007 window"}"#;
    tree.write(&format!("{C}/1/project.json"), title.as_bytes());
    tree.write(&format!("{C}/1/rain.mp4"), b"mp4");
    tree.write(&format!("{C}/2/project.json"), video("sub/clip.mp4").as_bytes());
    tree.write(&format!("{C}/2/sub/clip.mp4"), b"mp4");
    for (id, kind) in [("3", "scene"), ("4", "Web"), ("5", "application"), ("6", "preset")] {
        tree.write(&format!("{C}/{id}/project.json"), format!(r#"{{"type":"{kind}"}}"#).as_bytes());
    }
    tree.write(&format!("{C}/7/project.json"), video("../1/rain.mp4").as_bytes());
    tree.write(&format!("{C}/8/project.json"), video("/etc/passwd.mp4").as_bytes());
    tree.write(&format!("{C}/9/project.json"), video("out.mp4").as_bytes());
    let outside = tree.write("outside/secret.mp4", b"mp4");
    symlink(&outside, tree.0.join(format!("{C}/9/out.mp4"))).unwrap();
    symlink(tree.0.join(format!("{C}/1")), tree.0.join(format!("{C}/10"))).unwrap();
    let project = tree.write("outside/project.json", video("rain.mp4").as_bytes());
    tree.write(&format!("{C}/11/rain.mp4"), b"mp4");
    symlink(&project, tree.0.join(format!("{C}/11/project.json"))).unwrap();
    let big = format!(r#"{{"type":"video","file":"a.mp4","title":"{}"}}"#, "x".repeat(100 * 1024));
    tree.write(&format!("{C}/12/project.json"), big.as_bytes());
    tree.write(&format!("{C}/13/project.json"), b"{\"type\":\"video\",");
    tree.write(&format!("{C}/14/rain.mp4"), b"mp4");
    tree.write(&format!("{C}/15/project.json"), video("gone.mp4").as_bytes());
    tree.write(&format!("{C}/16/project.json"), video("huge.mp4").as_bytes());
    let huge = std::fs::File::create(tree.0.join(format!("{C}/16/huge.mp4"))).unwrap();
    huge.set_len(1100 * 1024 * 1024).unwrap();
    tree.write(&format!("{C}/17/project.json"), video("run.exe").as_bytes());
    tree.write(&format!("{C}/17/run.exe"), b"MZ");
    fifo(&tree.0.join(format!("{C}/18/project.json")));
    tree.write(&format!("{C}/19/project.json"), video("clip.mp4").as_bytes());
    fifo(&tree.0.join(format!("{C}/19/clip.mp4")));
    tree.write(&format!("{C}/20/project.json"), video("lnk/clip.mp4").as_bytes());
    tree.write(&format!("{C}/20/sub/clip.mp4"), b"mp4");
    symlink("sub", tree.0.join(format!("{C}/20/lnk"))).unwrap();
    tree.write(&format!("{C}/21/project.json"), br#"{"type":"video","file":7}"#);
    tree.write(&format!("{C}/22/project.json"), video("sub.mp4").as_bytes());
    std::fs::create_dir_all(tree.0.join(format!("{C}/22/sub.mp4"))).unwrap();
    std::fs::create_dir_all(tree.0.join(format!("{C}/notanid"))).unwrap();
    std::fs::create_dir_all(tree.0.join(format!("{C}/123456789012345678901"))).unwrap();
    tree.write(&format!("{C}/23"), b"a plain file");
}
