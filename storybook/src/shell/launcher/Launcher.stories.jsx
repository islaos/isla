// Shell/Launcher stories: the search in the island in each of its modes (apps and settings, calculator, emoji, clipboard), their empty states, a typed session and a live one.
import { ShellStory, scriptOf, still } from '../flows/ShellStory.jsx';
import { launch } from '../flows/shell-actions.js';

const at = (query, sel = 0, extra = {}) => ({ view: 'launcher', query, sel, ...extra });

export default {
  title: 'Shell/Launcher',
  component: ShellStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

export const Suggestions = still(
  at(''),
  'Opened with nothing typed: the running apps and the ones waiting for you.',
  520,
);
export const Search = still(
  at('ca', 1),
  'Typing "ca": matches that start with it first; the selected row says what Enter does.',
  520,
);
export const NoMatch = still(at('zebra'), 'Nothing matches: say so, and point at the next thing to try.', 520);
export const Calculator = still(at('= 12 * (3 + 4)'), 'Calculator mode (=): the answer large, the sum under it.', 520);
export const CalculatorUnfinished = still(at('= 12 * ('), 'An unfinished sum: a sentence instead of NaN.', 520);
export const Emoji = still(at(':', 9), 'Emoji mode (:): eight across, the selected one named in the footer.', 560);
export const EmojiSearch = still(at(':s', 1), 'Emoji named with "s".', 520);
export const Clipboard = still(at('>'), 'Clipboard mode (>): newest first, Enter pastes, Delete forgets.', 520);
export const ClipboardEmpty = still(
  at('>', 0, { clips: [] }),
  'An empty clipboard: what will appear here and for how long.',
  520,
);

// Search opens, "n" then "no" with the highlight gliding, a calculation,
// back to "no", Enter launches Notes from its row.
export const Flow = {
  args: {
    script: scriptOf({}, [
      { at: 0.4, state: at('') },
      { at: 1.0, state: { sel: 1 } },
      { at: 1.3, state: { sel: 2 } },
      { at: 1.8, state: { query: 'n', sel: 0 } },
      { at: 2.1, state: { query: 'no' } },
      { at: 2.6, state: { sel: 1 } },
      { at: 3.0, state: { sel: 0 } },
      { at: 3.6, state: { query: '= 4 * 18', sel: 0 } },
      { at: 4.6, state: { query: 'no', sel: 0 } },
      { at: 5.2, state: launch('notes', 'launcher', 0) },
    ]),
    caption: 'Open search, move the highlight, type, calculate, then Enter opens Notes from its row.',
  },
  parameters: { isla: { end: 6.6 } },
};

export const Interactive = {
  args: {
    script: scriptOf(at('')),
    interactive: true,
    caption:
      'Type to search; = calculates, : finds emoji, > shows the clipboard. Arrows or Ctrl+N/P move, Enter runs, right click a result, Esc closes.',
    height: 560,
  },
  parameters: { isla: { end: 1 } },
};
