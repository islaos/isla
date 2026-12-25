// The Files toolbar: Back and Forward, the path bar, search in this folder, Grid or List, the view options (sort and hidden files) and New folder, which becomes Empty Trash in the Trash.
import { Button } from '../../kit/buttons/Button.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { SegmentedControl } from '../../kit/controls/SegmentedControl.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { SearchField } from '../../kit/fields/TextField.jsx';
import { frame } from '../data/layout.js';
import { nameOfPath } from '../data/tree.js';
import { PathBar } from './PathBar.jsx';

// DeskToolbar.qml:17 40 high; the order Back, Forward, path, Search,
// List and Grid, Sort, Hidden, New folder, Shelf. Proposed: Sort and
// Hidden fold into one View options menu and the Shelf leaves the toolbar
// (it lives in the item menu), so the path bar gets the room; the search
// field takes the kit's 36 px field (today 180 x 34).
export const toolbarSpec = { height: 40, button: 36, search: 196, gap: 8 };

const modes = [
  { value: 'grid', label: 'Grid' },
  { value: 'list', label: 'List' },
];

// `state`, `count` the items listed, `act` ({back, forward, go, search,
// mode, viewMenu, newFolder, emptyTrash}). Empty Trash is hidden while
// the Trash is empty, New folder while Drive is down, and the path bar
// takes their slot. Grid or List and the view options hide while there is
// nothing to arrange (an empty folder, a read error, Drive signed out or
// offline); a search with no results and a folder being read keep them.
export function Toolbar({ state: st, count = 0, act = {} }) {
  const s = toolbarSpec;
  const trash = st.path === 'trash';
  const driveDown = st.path === 'drive' && st.drive && st.drive !== 'ready';
  const hideLast = (trash && !count) || driveDown;
  const hideView = driveDown || (!count && st.load !== 'loading' && !st.search);
  const fixed =
    s.button * 4 +
    4 +
    s.search +
    110 +
    s.gap * 5 -
    (hideLast ? s.button + s.gap : 0) -
    (hideView ? 110 + s.button + s.gap * 2 : 0);
  return (
    <div
      role="toolbar"
      aria-label="Files"
      style={{ display: 'flex', alignItems: 'center', gap: s.gap, height: s.height }}
    >
      <span style={{ display: 'flex', gap: 4 }}>
        <CircleButton
          glyph={glyphs.back}
          label="Back"
          size={s.button}
          variant="quiet"
          disabled={!st.back.length}
          onPress={act.back}
        />
        <CircleButton
          glyph={0xf0054}
          label="Forward"
          size={s.button}
          variant="quiet"
          disabled={!st.forward.length}
          onPress={act.forward}
        />
      </span>
      <PathBar path={st.path} width={frame.mainW - fixed} search={st.search} drop={st.drag?.overPath} onGo={act.go} />
      <div style={{ width: s.search, flex: 'none' }}>
        <SearchField
          value={st.search}
          onChange={act.search}
          placeholder="Search"
          label={`Search in ${nameOfPath(st.path)}`}
        />
      </div>
      {!hideView && (
        <SegmentedControl options={modes} value={st.mode} onChange={act.mode} label="View" style={{ flex: 'none' }} />
      )}
      {!hideView && (
        <CircleButton
          glyph={0xf04ba}
          label="View options"
          size={s.button}
          variant="quiet"
          onPress={act.viewMenu}
          aria-haspopup="menu"
        />
      )}
      {!hideLast &&
        (trash ? (
          <Button variant="destructive" size="sm" onPress={act.emptyTrash} style={{ flex: 'none' }}>
            Empty Trash
          </Button>
        ) : (
          <CircleButton glyph={0xf0257} label="New folder" size={s.button} variant="quiet" onPress={act.newFolder} />
        ))}
    </div>
  );
}
