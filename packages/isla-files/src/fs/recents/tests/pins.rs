// Tests of the exact xbel output.

use super::*;

const SMALL: &str = r#"<?xml version="1.0"?>
<xbel>
  <bookmark href="file:///a" added="A" modified="M">
    <info>
      <metadata>
        <bookmark:applications>
          <bookmark:application name="X" exec="&apos;x %u&apos;" modified="M" count="1"/>
        </bookmark:applications>
      </metadata>
    </info>
  </bookmark>
  <bookmark href="file:///bare"/>
</xbel>
"#;
const OPEN_A: &str = r#"<bookmark href="file:///a" added="A" modified="M">"#;
const OPEN_A_USED: &str = r#"<bookmark href="file:///a" added="A" modified="@" visited="@">"#;
const APP_X: &str = r#"<bookmark:application name="X" exec="&apos;x %u&apos;" modified="M" count="1"/>"#;
const APP_Y: &str = r#"<bookmark:application name="Y" exec="&apos;y %u&apos;" modified="@" count="1"/>"#;
const INFO_Y: &str = r#"    <info>
      <metadata owner="http://freedesktop.org">
        <mime:mime-type type="text/plain"/>
        <bookmark:applications>
          <bookmark:application name="Y" exec="&apos;y %u&apos;" modified="@" count="1"/>
        </bookmark:applications>
      </metadata>
    </info>
  </bookmark>"#;
const STAMP: &str = "2025-05-05T05:05:05.000000Z";

/// `add_bookmark` for app "Y" (exec "y"), stamps written as `@`.
fn add_y(text: &str, href: &str) -> String {
    add_bookmark(text, href, "text/plain", "Y", "y", STAMP).unwrap().replace(STAMP, "@")
}

#[test]
fn pins_exact_output() {
    let bumped = add_bookmark(SMALL, "file:///a", "text/plain", "X", "x", STAMP).unwrap();
    let app_x = r#"<bookmark:application name="X" exec="&apos;x %u&apos;" modified="@" count="2"/>"#;
    assert_eq!(bumped.replace(STAMP, "@"), SMALL.replace(OPEN_A, OPEN_A_USED).replace(APP_X, app_x));

    let close_apps = "        </bookmark:applications>";
    let with_y =
        SMALL.replace(OPEN_A, OPEN_A_USED).replace(close_apps, &format!("          {APP_Y}\n{close_apps}"));
    assert_eq!(add_y(SMALL, "file:///a"), with_y);

    let bare = r#"<bookmark href="file:///bare"/>"#;
    let filled = format!("<bookmark href=\"file:///bare\" modified=\"@\" visited=\"@\">\n{INFO_Y}");
    assert_eq!(add_y(SMALL, "file:///bare"), SMALL.replace(bare, &filled));

    let block =
        format!("  <bookmark href=\"file:///n\" added=\"@\" modified=\"@\" visited=\"@\">\n{INFO_Y}\n");
    assert_eq!(add_y(SMALL, "file:///n"), SMALL.replace("</xbel>", &format!("{block}</xbel>")));
    let inline = "<xbel><bookmark href=\"file:///a\"/></xbel>";
    assert_eq!(add_y(inline, "file:///n"), inline.replace("</xbel>", &format!("{block}</xbel>")));
    let fresh = concat!(
        "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<xbel version=\"1.0\"\n",
        "      xmlns:bookmark=\"http://www.freedesktop.org/standards/desktop-bookmarks\"\n",
        "      xmlns:mime=\"http://www.freedesktop.org/standards/shared-mime-info\"\n>\n",
    );
    assert_eq!(add_y(" \n", "file:///n"), format!("{fresh}{block}</xbel>"));

    let packed = "<xbel>\n<bookmark href=\"file:///a\">\n<bookmark:applications><bookmark:application \
                      name=\"X\" count=\"oops\"/></bookmark:applications>\n</bookmark>\n</xbel>\n";
    let open = "<bookmark href=\"file:///a\">";
    let used = "<bookmark href=\"file:///a\" modified=\"@\" visited=\"@\">";
    let inserted = format!("{used}\n          {APP_Y}");
    assert_eq!(add_y(packed, "file:///a"), packed.replace(open, &inserted));
    let bumped = add_bookmark(packed, "file:///a", "text/plain", "X", "x", STAMP).unwrap();
    let app_x = "<bookmark:application name=\"X\" count=\"1\" modified=\"@\"/>";
    let expected =
        packed.replace(open, used).replace("<bookmark:application name=\"X\" count=\"oops\"/>", app_x);
    assert_eq!(bumped.replace(STAMP, "@"), expected);

    let missing = add_bookmark("<foo/>", "file:///n", "text/plain", "Y", "y", STAMP).unwrap_err();
    assert_eq!(missing.to_string(), "recently-used.xbel has no <xbel> element");
    let broken = add_bookmark("<xbel><a></b></xbel>", "file:///n", "text/plain", "Y", "y", STAMP);
    assert!(broken.unwrap_err().to_string().starts_with("recently-used.xbel: ill-formed document"));
}
