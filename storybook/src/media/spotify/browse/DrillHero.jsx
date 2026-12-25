// The head of an album, playlist or artist page (browse/DrillHero.qml): a 96 px cover, the kind, the title 20/26 bold, its facts, and Play, Shuffle and Save.
import { Button } from '../../../kit/buttons/Button.jsx';
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { Cover } from '../../parts/Cover.jsx';
import { LikeButton } from '../../parts/LikeButton.jsx';
import { PlayButton } from '../../parts/Transport.jsx';

export const heroSpec = { height: 128, cover: 96, title: 20, titleLine: 26, gap: 16 };

// `item` a hero row from browse-items.js; `playing` whether its context
// plays now; `saved`; `onPlay()`, `onShuffle()`, `onSave()`.
export function DrillHero({ item, playing, saved, onPlay, onShuffle, onSave }) {
  const s = heroSpec;
  return (
    <div style={{ height: s.height, display: 'flex', alignItems: 'center', gap: s.gap, padding: '0 8px' }}>
      <Cover
        cover={item.cover}
        size={s.cover}
        radius={item.round ? s.cover / 2 : 14}
        style={{ boxShadow: '0 8px 22px rgba(0,0,0,0.28)' }}
      />
      <div style={{ flex: 1, minWidth: 0, display: 'grid', gap: 2 }}>
        <span
          style={{
            fontSize: 11,
            fontWeight: 700,
            letterSpacing: 0.6,
            textTransform: 'uppercase',
            color: 'var(--isla-inkFaint)',
          }}
        >
          {item.kind}
        </span>
        <h3
          style={{
            margin: 0,
            fontSize: s.title,
            lineHeight: `${s.titleLine}px`,
            fontWeight: 700,
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {item.title}
        </h3>
        <span
          style={{
            fontSize: 12.5,
            color: 'var(--isla-inkDim)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {item.facts}
        </span>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginTop: 8 }}>
          <PlayButton playing={playing} onPress={onPlay} size={40} />
          <CircleButton glyph={glyphs.shuffle} label="Shuffle play" size={36} variant="quiet" onPress={onShuffle} />
          {item.kind === 'Artist' ? (
            <Button size="sm" variant="secondary" onPress={onSave}>
              {saved ? 'Following' : 'Follow'}
            </Button>
          ) : (
            <LikeButton
              liked={saved}
              onPress={onSave}
              size={36}
              label={saved ? 'Remove from your library' : 'Save to your library'}
            />
          )}
        </div>
      </div>
    </div>
  );
}
