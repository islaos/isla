// Kit/Toast stories: plain, with a glyph and tone, with an action, a scripted show and dwell, and live buttons that raise toasts.
import { useHistory } from '../../clock/history.js';
import { Button } from '../buttons/Button.jsx';
import { glyphs } from '../core/glyphs.js';
import { Cell, Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { Toast, useToast } from './Toast.jsx';

export default {
  title: 'Kit/Toast',
  component: Toast,
  parameters: { isla: { end: 1 } },
};

export const Kinds = {
  parameters: { isla: { end: 1, timeline: false } },
  render: () => (
    <Stage>
      <Group>
        <Cell label="text">
          <Toast text="Copied to clipboard" />
        </Cell>
        <Cell label="success">
          <Toast text="Screenshot saved" glyph={glyphs.check} tone="success" />
        </Cell>
        <Cell label="danger">
          <Toast text="Could not connect" glyph={glyphs.alert} tone="danger" />
        </Cell>
        <Cell label="action">
          <Toast text="Moved to trash" glyph={glyphs.trash} action={{ label: 'Undo' }} />
        </Cell>
      </Group>
    </Stage>
  ),
};

// Shown at 0.3 s; dwells 2.6 s; leaves at 2.9 s.
const script = [
  { at: 0, state: { shown: false } },
  { at: 0.3, state: { shown: true } },
  { at: 2.9, state: { shown: false } },
];

function FlowStory() {
  const { state } = useHistory(script);
  return (
    <Stage width={520}>
      <Hint>
        Rises 8 px over 200 ms OutCubic while fading in over 180 ms, waits 2.6 s, then sinks and fades over 140 ms.
      </Hint>
      <OnSheet width={420} style={{ height: 160, display: 'flex', alignItems: 'flex-end', justifyContent: 'center' }}>
        <Toast shown={state.shown} text="Link copied" glyph={glyphs.link} />
      </OnSheet>
    </Stage>
  );
}

export const Flow = { render: () => <FlowStory />, parameters: { isla: { end: 3.4 } } };

function Live() {
  const t = useToast();
  return (
    <Stage width={520}>
      <OnSheet
        width={420}
        style={{ height: 200, display: 'grid', gridTemplateRows: '1fr auto', justifyItems: 'center' }}
      >
        <div style={{ display: 'flex', gap: 8, alignSelf: 'start' }}>
          <Button size="sm" glyph={glyphs.copy} onPress={() => t.show({ text: 'Copied to clipboard' })}>
            Copy
          </Button>
          <Button
            size="sm"
            variant="destructive"
            glyph={glyphs.trash}
            onPress={() =>
              t.show({
                text: 'Moved to trash',
                glyph: glyphs.trash,
                action: {
                  label: 'Undo',
                  onPress: () => t.show({ text: 'Restored', glyph: glyphs.check, tone: 'success' }),
                },
              })
            }
          >
            Delete
          </Button>
        </div>
        {t.toast ? (
          <Toast
            key={t.toast.at}
            appear
            shown={t.shown}
            text={t.toast.text}
            glyph={t.toast.glyph}
            tone={t.toast.tone}
            action={t.toast.action}
          />
        ) : null}
      </OnSheet>
      <Hint>Toasts with an action stay 5.6 s so there is time to read and reach Undo.</Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
