// Shelves (browse.css): a 20/28 bold head with an optional strapline and a "More" link, a row of two-line cards (cover 12 px, artists round) whose ink play disc rises over the cover on hover, and a page header for headings.
import { useState } from 'react';
import { Button } from '../../../kit/buttons/Button.jsx';
import { FocusRing, bare } from '../../../kit/core/Layers.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { usePressable } from '../../../kit/core/use-press.js';
import { Glyph } from '../../../pill/content/bits.jsx';
import { Cover } from '../../parts/Cover.jsx';
import { ytSpec } from '../yt-model.js';

const playDisc = 40;

// A card: pressing opens it; the play disc plays it without opening.
export function Card({ card, size = ytSpec.shelf.card, on = {} }) {
  const s = ytSpec.shelf;
  const { handlers, look } = usePressable({}, 'tile');
  const [inside, setInside] = useState(false);
  const radius = card.round ? size / 2 : s.cardRadius;
  const rise = inside || look.focus > 0 ? 1 : 0;
  const menu = on.menu ? { onContextMenu: (e) => on.menu(e, { open: card.open, title: card.title }) } : {};
  return (
    <div
      style={{ position: 'relative', width: size, flex: 'none' }}
      onPointerEnter={() => setInside(true)}
      onPointerLeave={() => setInside(false)}
      {...menu}
    >
      <button
        type="button"
        aria-label={`${card.title}, ${card.sub}`}
        onClick={() => on.open?.(card.open)}
        {...handlers}
        style={{
          ...bare,
          position: 'relative',
          display: 'grid',
          gap: 8,
          width: size,
          textAlign: card.round ? 'center' : 'left',
          transform: `scale(${look.scale})`,
        }}
      >
        <span style={{ position: 'relative', display: 'block' }}>
          <Cover cover={card.cover} size={size} radius={radius} shade={look.hover * 0.5} />
          <FocusRing level={look.focus} radius={radius} offset={2} />
        </span>
        <span style={{ display: 'grid', gap: 2, minWidth: 0 }}>
          <span
            style={{
              fontSize: s.title,
              fontWeight: 600,
              color: 'var(--isla-ink)',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {card.title}
          </span>
          <span
            style={{
              fontSize: s.sub,
              color: 'var(--isla-inkDim)',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {card.sub}
          </span>
        </span>
      </button>
      {on.play && !card.round ? (
        <button
          type="button"
          aria-label={`Play ${card.title}`}
          tabIndex={-1}
          onClick={() => on.play(card.open)}
          style={{
            ...bare,
            position: 'absolute',
            right: 10,
            top: size - playDisc - 10,
            width: playDisc,
            height: playDisc,
            borderRadius: '50%',
            background: 'var(--isla-ink)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            boxShadow: '0 4px 12px var(--isla-shadow)',
            opacity: rise,
            transform: `translateY(${(1 - rise) * 8}px)`,
            transition: 'opacity 160ms ease-out, transform 200ms cubic-bezier(0.23, 1, 0.32, 1)',
            pointerEvents: rise ? 'auto' : 'none',
          }}
        >
          <Glyph code={glyphs.play} size={20} color="var(--isla-sheet)" />
        </button>
      ) : null}
    </div>
  );
}

// A shelf head: `title`, `strap` above it, `more` ({label, onPress}).
export function ShelfHead({ title, strap, more }) {
  const s = ytSpec.shelf;
  return (
    <div
      style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', gap: 12, marginBottom: 12 }}
    >
      <div style={{ display: 'grid' }}>
        {strap ? <span style={{ fontSize: 12, color: 'var(--isla-inkFaint)' }}>{strap}</span> : null}
        <h2
          style={{
            margin: 0,
            fontSize: s.head,
            lineHeight: `${s.headLine}px`,
            fontWeight: 700,
            color: 'var(--isla-ink)',
          }}
        >
          {title}
        </h2>
      </div>
      {more ? (
        <Button size="sm" variant="quiet" trailing={glyphs.chevronRight} onPress={more.onPress}>
          {more.label}
        </Button>
      ) : null}
    </div>
  );
}

// A shelf of cards on one line; the ones past the width wait behind
// "More" rather than a clipped half card.
export function Shelf({ shelf, strap, on, fit = 4, size, more }) {
  return (
    <section aria-label={shelf.title}>
      <ShelfHead title={shelf.title} strap={strap} more={more} />
      <div style={{ display: 'flex', gap: ytSpec.shelf.cardGap }}>
        {shelf.cards.slice(0, fit).map((card) => (
          <Card key={card.key} card={card} size={size} on={on} />
        ))}
      </div>
    </section>
  );
}
