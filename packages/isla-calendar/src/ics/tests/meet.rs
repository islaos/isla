//! Tests of the Meet link and the people an event lists.

use super::events;
use crate::ics::meet_from_text;

/// One invite with people, a room and an alarm, and one with only a link.
const INVITE: &[&str] = &[
    "BEGIN:VEVENT",
    "UID:m",
    "DTSTART:20261006T100000Z",
    "DTEND:20261006T110000Z",
    "X-GOOGLE-CONFERENCE:https://meet.google.com/xkp-qwrt-tyu",
    "DESCRIPTION:Agenda",
    "ORGANIZER;CN=Camila Duarte:mailto:camila@trabalho.example",
    "ATTENDEE;CN=Camila Duarte;PARTSTAT=ACCEPTED:mailto:camila@trabalho.example",
    "ATTENDEE;CN=voce@trabalho.example;PARTSTAT=TENTATIVE;ROLE=OPT-PARTICIPANT:mailto:voce@trabalho.example",
    "ATTENDEE;CUTYPE=RESOURCE;CN=Ipanema room;PARTSTAT=ACCEPTED:mailto:room@resource.calendar.google.com",
    "BEGIN:VALARM",
    "ACTION:DISPLAY",
    "DESCRIPTION:This is an event reminder",
    "END:VALARM",
    "END:VEVENT",
    "BEGIN:VEVENT",
    "UID:l",
    "DTSTART:20261006T100000Z",
    "DESCRIPTION:Entrar: https://meet.google.com/abc-defg-hij?pli=1",
    "END:VEVENT",
];

#[test]
fn reads_meet_people_and_skips_alarms() {
    let list = events(INVITE);
    let m = list.iter().find(|e| e.ical_uid == "m").unwrap();
    let meet = m.meet.as_ref().unwrap();
    assert_eq!((meet.code.as_str(), meet.source.as_str()), ("xkp-qwrt-tyu", "conferenceData"));
    assert_eq!(m.description, "Agenda");
    assert_eq!((m.my_response.as_str(), m.room.as_str()), ("tentative", "Ipanema room"));
    assert_eq!(m.attendees.len(), 2);
    assert!(m.attendees[0].organizer && m.attendees[1].is_self && m.attendees[1].optional);
    assert_eq!(m.organizer.display_name, "Camila Duarte");
    let l = list.iter().find(|e| e.ical_uid == "l").unwrap();
    assert_eq!(
        l.meet.as_ref().map(|m| (m.uri.as_str(), m.source.as_str())),
        Some(("https://meet.google.com/abc-defg-hij", "description"))
    );
    assert_eq!(l.my_response, "accepted");
    assert_eq!(meet_from_text("meet.google.com/abc-defg-hijk"), None);
}
