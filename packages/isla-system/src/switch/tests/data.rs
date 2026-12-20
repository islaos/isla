//! Fixture excerpts, inline.

/// switch-ok.jsonl: one `nix build` of 7 derivations, progress lines only.
pub(super) const OK: &str = r#"{"action":"msg","level":3,"msg":"these 7 derivations will be built:"}
{"action":"start","id":8581181448650795,"level":0,"parent":0,"text":"","type":102}
{"action":"start","id":8581181448650796,"level":0,"parent":0,"text":"","type":104}
{"action":"start","id":8581181448650797,"level":0,"parent":0,"text":"","type":103}
{"action":"result","fields":[0,0,0,0],"id":8581181448650796,"type":105}
{"action":"result","fields":[0,0,0,0],"id":8581181448650797,"type":105}
{"action":"result","fields":[101,0],"id":8581181448650795,"type":106}
{"action":"result","fields":[0,1,0,0],"id":8581181448650796,"type":105}
{"action":"result","fields":[0,7,0,0],"id":8581181448650796,"type":105}
{"action":"start","fields":["/nix/store/y6mxifm0qkpicnwsfybv1ya62ljxgsf1-isla-fixture-1.drv","",1,1],"id":8581181448650799,"level":3,"parent":0,"text":"building","type":105}
{"action":"result","fields":[0,7,1,0],"id":8581181448650796,"type":105}
{"action":"result","fields":["building part 1"],"id":8581181448650799,"type":101}
{"action":"result","fields":[1,8,1,0],"id":8581181448650796,"type":105}
{"action":"stop","id":8581181448650799}
{"action":"result","fields":[4,8,1,0],"id":8581181448650796,"type":105}
{"action":"result","fields":[6,8,0,0],"id":8581181448650796,"type":105}
{"action":"result","fields":[7,8,0,0],"id":8581181448650796,"type":105}
{"action":"stop","id":8581181448650797}
{"action":"stop","id":8581181448650796}
{"action":"stop","id":8581181448650795}"#;

/// switch-fail.jsonl: the top derivation fails, then nix's level 0 error.
pub(super) const FAIL: &str = r#"{"action":"start","id":8602007745069100,"level":0,"parent":0,"text":"","type":104}
{"action":"start","id":8602007745069101,"level":0,"parent":0,"text":"","type":103}
{"action":"result","fields":[6,7,1,0],"id":8602007745069100,"type":105}
{"action":"result","fields":["error: fixture failed on purpose"],"id":8602007745069109,"type":101}
{"action":"result","fields":[6,7,0,1],"id":8602007745069100,"type":105}
{"action":"stop","id":8602007745069101}
{"action":"stop","id":8602007745069100}
{"action":"msg","column":null,"file":null,"level":0,"line":null,"msg":"\u001b[31;1merror:\u001b[0m Cannot build '\u001b[35;1m/nix/store/yvcqnkyysp0g6qnzxf8m27g8vb0a9bcm-isla-fixture-top.drv\u001b[0m'.\n       Reason: \u001b[31;1mbuilder failed with exit code 1\u001b[0m.\n       Output paths:\n         \u001b[35;1m/nix/store/6mqr25qlizq8gp53f03ckhm41wr4ckg2-isla-fixture-top\u001b[0m\n       Last 2 log lines:\n       > error: fixture failed on purpose\nFor full logs, run:\n  \u001b[1mnix log /nix/store/yvcqnkyysp0g6qnzxf8m27g8vb0a9bcm-isla-fixture-top.drv\u001b[0m"}"#;
