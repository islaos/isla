// The guide (frame.css): a raised card down the left from the top to above the player bar, 40 px entries with 12 px corners, the lit page on fill-hover, then your playlists with their covers.
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { usePressable } from '../../../kit/core/use-press.js';
import { Glyph } from '../../../pill/content/bits.jsx';
import { playlists } from '../../data/catalog.js';
import { Cover } from '../../parts/Cover.jsx';
import { mediaGlyphs } from '../../parts/Transport.jsx';
import { ytSpec } from '../yt-model.js';

const pages = [
  { id: 'home', label: 'Home', glyph: mediaGlyphs.home },
  { id: 'explore', label: 'Explore', glyph: mediaGlyphs.explore },
  { id: 'library', label: 'Library', glyph: mediaGlyphs.playlist },
];

function Entry({ lit, label, lead, sub, onPress }) {
  const g = ytSpec.guide;
  const { handlers, look } = usePressable({}, 'row');
  return (
    <button
      type="button"
      aria-current={lit ? 'page' : undefined}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        position: 'relative',
        width: '100%',
        minHeight: g.item,
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        padding: '4px 12px',
        borderRadius: g.itemRadius,
        color: lit ? 'var(--isla-ink)' : 'var(--isla-inkDim)',
        transform: `scale(${look.scale})`,
        textAlign: 'left',
      }}
    >
      {lit ? (
        <span
          aria-hidden="true"
          style={{ position: 'absolute', inset: 0, borderRadius: g.itemRadius, background: 'var(--isla-fillHover)' }}
        />
      ) : null}
      <StateFills hover={lit ? 0 : look.hover} press={look.press} radius={g.itemRadius} />
      <FocusRing level={look.focus} radius={g.itemRadius} offset={-1} />
      <span style={{ position: 'relative', display: 'flex', flex: 'none' }}>{lead}</span>
      <span style={{ position: 'relative', minWidth: 0, display: 'grid' }}>
        <span
          style={{ fontSize: 14, fontWeight: 600, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}
        >
          {label}
        </span>
        {sub ? <span style={{ fontSize: 12, color: 'var(--isla-inkFaint)' }}>{sub}</span> : null}
      </span>
    </button>
  );
}

// `state` for the lit page; `on` ({page(id), open(target)}).
export function Guide({ state: st, on = {} }) {
  const g = ytSpec.guide;
  const top = ytSpec.gap;
  const h = ytSpec.bar.y - 2 * ytSpec.gap;
  const openId = st.page === 'open' && st.open?.kind === 'playlist' ? st.open.id : null;
  return (
    <nav
      aria-label="YouTube Music"
      style={{
        position: 'absolute',
        left: ytSpec.gap,
        top,
        width: g.w,
        height: h,
        boxSizing: 'border-box',
        padding: 8,
        borderRadius: 16,
        background: 'var(--isla-raised)',
        display: 'grid',
        alignContent: 'start',
        gap: 2,
      }}
    >
      {pages.map((p) => (
        <Entry
          key={p.id}
          lit={st.page === p.id}
          label={p.label}
          lead={<Glyph code={p.glyph} size={20} color="currentColor" />}
          onPress={() => on.page?.(p.id)}
        />
      ))}
      <span aria-hidden="true" style={{ height: 1, margin: '8px 8px', background: 'var(--isla-line)' }} />
      <span style={{ padding: '2px 12px 6px', fontSize: 12, color: 'var(--isla-inkFaint)' }}>Playlists</span>
      {['liked', 'estrada'].map((id) => (
        <Entry
          key={id}
          lit={openId === id}
          label={playlists[id].title}
          sub={id === 'liked' ? `${st.liked.length} ${st.liked.length === 1 ? 'song' : 'songs'}` : 'Playlist'}
          lead={<Cover cover={playlists[id].cover} size={32} radius={6} />}
          onPress={() => on.open?.({ kind: 'playlist', id })}
        />
      ))}
    </nav>
  );
}
