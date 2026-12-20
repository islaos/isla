// Tests of the VDF parser.

use super::*;

fn s(text: &str) -> Node {
    Node::Str(text.into())
}

#[test]
fn reads_tokens_comments_and_escapes() {
    let text = b"// head\n\"a\" \"x\\\\y\\\"z\\n\\t\\q\"  bare value\n\"m\" { // c\n k {} }";
    let doc = parse(text).unwrap();
    assert_eq!(doc[0], ("a".into(), s("x\\y\"z\n\t\\q")));
    assert_eq!(doc[1], ("bare".into(), s("value")));
    assert_eq!(doc[2], ("m".into(), Node::Map(vec![("k".into(), Node::Map(vec![]))])));
    assert_eq!(get(&doc, "M"), Some(&doc[2].1));
}

#[test]
fn refuses_malformed_input() {
    for bad in ["\"a\"", "\"a\" {", "\"a\" }", "}", "{ }", "\"a\" \"b", "\"a\" \"b\\", "a {\"b\" \"c\"} }"] {
        assert_eq!(parse(bad.as_bytes()), None, "{bad}");
    }
    assert_eq!(parse(b""), Some(vec![]));
    assert_eq!(parse(b"// only a comment"), Some(vec![]));
}

#[test]
fn caps_depth_and_size() {
    let nest = |n: usize| format!("{}{}", "a {".repeat(n), "}".repeat(n));
    assert_eq!(depth(&parse(nest(16).as_bytes()).unwrap()), 16);
    assert_eq!(parse(nest(17).as_bytes()), None);
    assert_eq!(parse(nest(100_000).as_bytes()), None, "no stack overflow");
    let big = format!("\"a\" \"{}\"", "x".repeat(MAX_SIZE));
    assert_eq!(parse(big.as_bytes()), None);
}
