//! The helper's clock against the island's.

use std::collections::HashMap;

use serde_json::json;

use super::super::Shared;
use super::super::engine::Engine;
use super::super::time::zone::Zone;
use crate::proto::Req;

#[test]
fn an_op_from_the_islands_clock_is_never_in_the_helpers_future() {
    let mut s =
        Shared { engine: Engine::new(Zone::named(chrono_tz::UTC)), offset: 0, removes: HashMap::new() };
    let at = s.now() + 5;
    s.keep_up(&Req::parse(&json!({ "cmd": "live", "op": "leave", "at": at }).to_string()).unwrap());
    assert!(s.now() >= at);
    let offset = s.offset;
    s.keep_up(&Req::parse(&json!({ "cmd": "live", "op": "leave", "at": at - 60_000 }).to_string()).unwrap());
    assert_eq!(s.offset, offset);
}
