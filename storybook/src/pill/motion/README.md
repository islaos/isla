# Pill motion

Motion for the pill, all pure functions of the story history and the story time. `tween.js` replays the Qt tweens (Reveal, MediaSlot) from history. `deck.js` holds the pager: its position spring, the row sizes, the blended shape and how each page looks. `pill-motion.js` ports PillMotion. It steps the width, height and radius springs at 120 frames per second, from 0 to the current instant. Stepping is needed because each change picks a different pair, and the springs then follow the pager directly. `frame.js` gathers all of this into one frame for `Pill.jsx`.
