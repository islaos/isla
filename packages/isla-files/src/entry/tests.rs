// Tests of entry.

use super::*;

#[test]
fn kinds() {
    assert_eq!(kind_of("a.PNG", &mime_of("a.PNG", false), false, false), "image");
    assert_eq!(kind_of("a.pdf", &mime_of("a.pdf", false), false, false), "pdf");
    assert_eq!(kind_of("a.mkv", &mime_of("a.mkv", false), false, false), "video");
    assert_eq!(kind_of("main.rs", &mime_of("main.rs", false), false, false), "code");
    assert_eq!(kind_of("notes.md", &mime_of("notes.md", false), false, false), "text");
    assert_eq!(kind_of("x", &mime_of("x", false), false, true), "executable");
    assert_eq!(kind_of("d", "inode/directory", true, true), "folder");
}
