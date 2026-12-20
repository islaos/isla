//! Tests of the modified UTF-7 round trip.

use super::*;

#[test]
fn modified_utf7_round_trips() {
    assert_eq!(decode("[Gmail]/Todos os e-mails"), "[Gmail]/Todos os e-mails");
    assert_eq!(decode("Fam&AO0-lia"), "Família");
    assert_eq!(decode("A &- B"), "A & B");
    assert_eq!(decode("&ZeVnLIqe-"), "日本語");
    for text in ["Família", "A & B", "日本語/Ação", "plain"] {
        assert_eq!(decode(&encode(text)), text);
    }
    assert_eq!(encode("Família"), "Fam&AO0-lia");
}
