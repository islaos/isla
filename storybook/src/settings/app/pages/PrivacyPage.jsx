// Clipboard and privacy: the clipboard history and what it keeps, clearing it, and the in use dots on the pill.
import { Button } from '../../../kit/buttons/Button.jsx';
import { Toggle } from '../../../kit/controls/Toggle.jsx';
import { Group, SettingLine } from '../../parts/Group.jsx';
import { g } from '../../parts/glyphs-extra.js';

export function PrivacyPage({ st, act, look }) {
  const p = st.prefs;
  const t = (key, label) => (
    <Toggle
      checked={p[key]}
      onChange={(v) => act.pref(key, v)}
      label={label}
      disabled={key !== 'clip' && key !== 'dots' && !p.clip}
    />
  );
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="Clipboard" look={look(0)}>
        <SettingLine
          glyph={g.clipboard}
          title="Clipboard history"
          detail="cliphist, 200 items, in ~/.cache. Super+V shows them."
          control={t('clip', 'Clipboard history')}
        />
        <SettingLine
          title="Keep copies after the app closes"
          indent
          off={!p.clip}
          control={t('keepClips', 'Keep copies after the app closes')}
        />
        <SettingLine
          title="Skip password managers"
          detail="Copies marked secret are never stored"
          indent
          off={!p.clip}
          control={t('skipPasswords', 'Skip password managers')}
        />
        <SettingLine
          title="Clear history"
          detail="Pinned items too"
          indent
          off={!p.clip}
          control={
            <Button
              variant="destructive"
              size="sm"
              glyph={g.deleteOutline}
              disabled={!p.clip}
              onPress={() => act.toast('Clipboard history cleared', g.deleteOutline)}
            >
              Clear
            </Button>
          }
        />
      </Group>
      <Group label="Microphone, camera and screen" look={look(1)}>
        <SettingLine
          glyph={g.microphone}
          tint="attention"
          title="Show in-use dots on the pill"
          detail="Microphone, camera and screen sharing. The Control center lists them either way."
          control={t('dots', 'Show in-use dots on the pill')}
        />
      </Group>
    </div>
  );
}
