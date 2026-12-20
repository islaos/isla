//! Fake mode's writes: `act` on whole threads, `send` filed in Sent in
//! the source's thread, `attachment` saved like the real one.

mod apply;
mod outgoing;

pub use apply::act;
pub use outgoing::{attachment, send};
