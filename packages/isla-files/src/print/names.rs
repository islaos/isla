//! IPP enum values as the names the protocol reports (printer and job
//! states, print qualities), and state-reason cleanup.

pub(super) fn printer_state(state: i32) -> &'static str {
    match state {
        4 => "processing",
        5 => "stopped",
        _ => "idle",
    }
}

pub(super) fn job_state(state: i32) -> &'static str {
    match state {
        4 => "held",
        5 => "processing",
        6 => "stopped",
        7 => "canceled",
        8 => "aborted",
        9 => "completed",
        _ => "pending",
    }
}

/// `none` is IPP's way of saying the list is empty.
pub(super) fn reasons(list: Vec<String>) -> Vec<String> {
    list.into_iter().filter(|r| r != "none").collect()
}

pub(super) fn quality_name(value: i32) -> Option<&'static str> {
    match value {
        3 => Some("draft"),
        4 => Some("normal"),
        5 => Some("high"),
        _ => None,
    }
}

pub(super) fn quality_value(name: &str) -> Option<i32> {
    (3..=5).find(|&v| quality_name(v) == Some(name))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn qualities() {
        assert_eq!(quality_value("draft"), Some(3));
        assert_eq!(quality_value("high"), Some(5));
        assert_eq!(quality_value("best"), None);
        assert_eq!(quality_name(4), Some("normal"));
    }
}
