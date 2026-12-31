// The `value` spring (0.42 / 0.9): how a control travels to a value it did not get from the pointer.
import qs.ui

// Set `window` to the item's own, and `follow` while the pointer or a key
// owns the value: a slider under the finger is never sprung.
Spring {
    response: 0.42
    dampingFraction: 0.9
    epsilon: 0.001
}
