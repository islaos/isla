# Pill motion

Motion for the pill, all pure functions of the story history and the story time.

`tween.js` replays the Qt tweens (Reveal, MediaSlot) from history. `deck.js` holds the pager: its position spring, the row sizes, the blended shape and how each page looks. `pill-motion.js` ports PillMotion. It steps the width, height and radius springs at 120 frames per second, from 0 to the current instant. Stepping is needed because each change picks a different pair, and the springs then follow the pager directly. `frame.js` gathers all of this into one frame for `Pill.jsx`.

<!-- pages:start -->

## Files

- `deck.js`: The glance pager in story time: the deck position spring, each row's size, the blended pill shape and each page's slide, shrink, blur and fade.
- `frame.js`: One frame of the island at story time: the activity on screen, the body's springs, the pager's position and rows, and every reveal's progress.
- `pill-motion.js`: Port of shell/pill/PillMotion.qml: the body's width, height and radius springs, each on its own pair, stepped frame by frame in story time.
- `tween.js`: Qt's eased tweens (Behavior, Reveal) replayed from a history of target changes, so any instant of story time is exact.

<!-- pages:end -->
