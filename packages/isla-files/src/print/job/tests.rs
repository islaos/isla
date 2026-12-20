// Tests of job.

use super::*;

#[test]
fn page_ranges() {
    assert_eq!(parse_pages("1-3,5").unwrap(), [(1, 3), (5, 5)]);
    assert_eq!(parse_pages(" 7 , 2-4 ").unwrap(), [(2, 4), (7, 7)]);
    assert!(parse_pages("").unwrap().is_empty());
    for bad in ["a", "0", "3-1", "1-", "-2", "1-3,2", "1..3"] {
        assert!(parse_pages(bad).is_err(), "{bad} should fail");
    }
}
