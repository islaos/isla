// The Control center inside the island: the front page and the page stack, each sliding in from its side with its head first and its groups staggered after.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { alive, pageProgress, pageStyle, staggerOf } from '../parts/PageMotion.jsx';
import { WallpaperPage } from '../app/pages/WallpaperPage.jsx';
import { layouts } from '../data/fixtures.js';
import { cardSize, cardSpec, headOf } from './control-model.js';
import { ControlHead, LayoutChip } from './ControlHead.jsx';
import { FrontPage } from './FrontPage.jsx';
import { BluetoothPage } from './pages/BluetoothPage.jsx';
import { DisplayPage } from './pages/DisplayPage.jsx';
import { NetworkPage } from './pages/NetworkPage.jsx';
import { PowerPage } from './pages/PowerPage.jsx';
import { SoundPage } from './pages/SoundPage.jsx';
import { g } from '../parts/glyphs-extra.js';

export const controlPages = {
  front: FrontPage,
  network: NetworkPage,
  bluetooth: BluetoothPage,
  sound: SoundPage,
  display: DisplayPage,
  power: PowerPage,
  wallpaper: WallpaperPage,
};

function trailingOf(page, st, act) {
  if (page === 'front')
    return (
      <LayoutChip
        code={layouts.find((l) => l.id === st.prefs.layouts[0])?.code ?? 'US'}
        onPress={() => act.pref('layouts', [...st.prefs.layouts.slice(1), st.prefs.layouts[0]])}
      />
    );
  if (page === 'wallpaper')
    return (
      <CircleButton
        glyph={g.appCog}
        label="Open in Settings"
        size={40}
        variant="quiet"
        onPress={() => act.openSettings('wallpaper')}
      />
    );
  return null;
}

// One page: its head and its body, scrolling inside the card when taller.
// The scroll bar's width (theme/scrollbar.css): the page's right padding gives it back, so the page keeps its laid-out width and the bar sits in the card's margin.
const SCROLLBAR = 10;

function PageLayer({ id, history, time, st, act, width }) {
  const on = (s) => s.view === 'control' && (s.cpage ?? 'front') === id;
  if (!alive(history, time, on)) return null;
  const p = pageProgress(history, time, on);
  const look = staggerOf(history, time, on);
  const head = headOf(st, id);
  const Page = controlPages[id];
  const h = cardSize({ ...st, cpage: id }).h;
  const inner = width - 2 * cardSpec.padX;
  return (
    <div
      aria-hidden={on(st) ? undefined : true}
      style={{ position: 'absolute', left: 0, top: 0, width, height: h, ...pageStyle(p, id === 'front' ? -1 : 1) }}
    >
      <div style={{ position: 'absolute', left: cardSpec.padX, right: cardSpec.padX, top: cardSpec.pad }}>
        <ControlHead
          title={head.title}
          sub={head.sub}
          glyph={head.glyph}
          onBack={id === 'front' ? undefined : () => act.cpage('front')}
          trailing={trailingOf(id, st, act)}
          look={look(-2)}
        />
      </div>
      <div
        style={{
          position: 'absolute',
          left: 0,
          right: 0,
          top: cardSpec.pad + cardSpec.head + cardSpec.gap,
          bottom: 0,
          overflowY: id === 'front' ? 'visible' : 'auto',
          scrollbarGutter: id === 'front' ? undefined : 'stable',
          padding: `0 ${id === 'front' ? cardSpec.padX : cardSpec.padX - SCROLLBAR}px ${cardSpec.gap}px ${cardSpec.padX}px`,
          boxSizing: 'border-box',
        }}
      >
        <Page st={st} time={time} act={act} look={look} width={inner} />
      </div>
    </div>
  );
}

// `history`, `time`, `state`, `act`, `width` the island's current width.
// Every page is laid out at its own width, centred in the body, so the
// card can grow to 640 for the wallpaper without the text reflowing.
export function ControlCard({ history, time, state: st, act, width }) {
  const ids = Object.keys(controlPages);
  return (
    <div role="dialog" aria-label="Control center" style={{ position: 'absolute', inset: 0 }}>
      {ids.map((id) => {
        const w = id === 'wallpaper' ? cardSpec.wide : cardSpec.width;
        return (
          <div key={id} style={{ position: 'absolute', top: 0, left: (width - w) / 2, width: w }}>
            <PageLayer id={id} history={history} time={time} st={st} act={act} width={w} />
          </div>
        );
      })}
    </div>
  );
}
