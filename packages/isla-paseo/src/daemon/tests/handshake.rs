//! Tests of the hello, the subscriptions and the response frame.

use std::sync::mpsc;
use std::time::Duration;

use serde_json::{Value, json};

use super::*;
use crate::daemon::serve;
use crate::daemon::session::Session;
use crate::proto::Req;
use crate::tracker::Tracker;

#[test]
fn speaks_hello_subscribes_and_sends_the_response() {
    let (seen_tx, seen) = mpsc::channel::<Value>();
    let (endpoint, server) = daemon(move |mut peer| {
        let hello = read(&mut peer);
        seen_tx.send(hello).unwrap();
        let info = json!({ "status": "server_info", "serverId": "srv_live" });
        write(&mut peer, json!({ "type": "session", "message": { "type": "status", "payload": info } }));
        let events = read(&mut peer)["message"].clone();
        let fetch = read(&mut peer)["message"].clone();
        seen_tx.send(events).unwrap();
        seen_tx.send(fetch).unwrap();
        let payload = json!({ "requestId": "x", "entries": [waiting_agent()], "pageInfo": {} });
        write(
            &mut peer,
            json!({ "type": "session", "message": { "type": "fetch_agents_response", "payload": payload } }),
        );
        loop {
            let frame = read(&mut peer);
            if frame["message"]["type"] == "agent_permission_response" {
                seen_tx.send(frame["message"].clone()).unwrap();
                break;
            }
        }
    });
    let (requests_tx, requests) = mpsc::channel();
    thread::spawn(move || {
        thread::sleep(Duration::from_millis(400));
        let line = r#"{"id":1,"cmd":"respond","agentId":"a1","requestId":"p1","actionId":"once"}"#;
        requests_tx.send(Req::parse(line).unwrap()).unwrap();
        thread::sleep(Duration::from_secs(5));
    });
    let mut tracker = Tracker::default();
    let mut session = Session::open(&endpoint, &mut tracker).map_err(|e| format!("{e:?}")).unwrap();
    assert_eq!(session.server_id, "srv_live", "server_info wins over paseo.pid");
    let ended = session.run(&requests, serve);
    assert!(ended.is_err(), "the server closing ends the session");
    server.join().unwrap();

    let hello = seen.recv().unwrap();
    assert_eq!((hello["type"].as_str(), hello["clientType"].as_str()), (Some("hello"), Some("cli")));
    assert_eq!(hello["auth"], json!({ "kind": "localCredential", "token": "A".repeat(43) }));
    assert_eq!(hello["capabilities"]["explicit_event_subscriptions"], true);
    let events = seen.recv().unwrap();
    assert_eq!(events["type"], "session.events.set_subscription.request");
    assert_eq!(events["notifications"], false);
    assert!(events["events"].as_array().unwrap().contains(&json!("agent_permission_request")));
    let fetch = seen.recv().unwrap();
    assert_eq!(
        (fetch["type"].as_str(), fetch["scope"].as_str()),
        (Some("fetch_agents_request"), Some("active"))
    );
    assert!(fetch["subscribe"].is_object());
    let response = seen.recv().unwrap();
    assert_eq!(response["agentId"], "a1");
    assert_eq!(response["requestId"], "p1");
    assert_eq!(response["response"], json!({ "behavior": "allow", "selectedActionId": "once" }));
}
