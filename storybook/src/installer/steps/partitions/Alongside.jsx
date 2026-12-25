// Install alongside: shrink the largest partition and give the room to islaOS, with the split bar to drag.
import { Banner } from '../../parts/Cards.jsx';
import { SplitBar } from '../../parts/SplitBar.jsx';
import { minRoot } from '../../data/fixtures.js';

export function Alongside({ st, set }) {
  return (
    <>
      <Banner tone="note" title="Your files stay.">
        Windows keeps its data and shrinks to make room. Back up what matters first: resizing is safe, but never risk
        free.
      </Banner>
      <h3 style={{ margin: '20px 0 8px', fontSize: 13 }}>Drag the handle to share the space</h3>
      <SplitBar
        name="Windows"
        size={509}
        used={214}
        split={st.split}
        min={minRoot}
        onChange={(split) => set({ split })}
      />
      <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 10, fontSize: 13 }}>
        <span>
          <strong>Windows</strong>, {509 - st.split} GB
          <br />
          <span style={{ color: 'var(--isla-inkDim)', fontSize: 12 }}>214 GB in use, at least 8 GB stays free</span>
        </span>
        <span style={{ textAlign: 'right' }}>
          <strong style={{ color: 'var(--isla-accent)' }}>islaOS</strong>, {st.split} GB
          <br />
          <span style={{ color: 'var(--isla-inkDim)', fontSize: 12 }}>at least {minRoot} GB</span>
        </span>
      </div>
    </>
  );
}
