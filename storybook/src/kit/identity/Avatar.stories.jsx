// Kit/Avatar stories: initials on the five tones, sizes, square and glyph faces, presence dots.
import { glyphs } from '../core/glyphs.js';
import { Cell, Group, Stage } from '../core/Specimen.jsx';
import { Avatar, presenceColors } from './Avatar.jsx';
import { people } from './fixtures.js';

export default {
  title: 'Kit/Avatar',
  component: Avatar,
  parameters: { isla: { end: 1, timeline: false } },
};

export const Faces = {
  render: () => (
    <Stage>
      <Group title="initials, tone from the name">
        {people.map((name) => (
          <Cell key={name} label={name}>
            <Avatar name={name} />
          </Cell>
        ))}
      </Group>
      <Group title="sizes">
        {[20, 28, 36, 44, 56].map((size) => (
          <Cell key={size} label={`${size}`}>
            <Avatar name="Iris Moreau" size={size} />
          </Cell>
        ))}
      </Group>
      <Group title="shapes and glyphs">
        <Cell label="square (a channel)">
          <Avatar name="Design team" shape="square" />
        </Cell>
        <Cell label="glyph">
          <Avatar name="Bot" glyph={glyphs.robot} />
        </Cell>
        <Cell label="single name">
          <Avatar name="Kenji" />
        </Cell>
      </Group>
      <Group title="presence">
        {Object.keys(presenceColors).map((p) => (
          <Cell key={p} label={p}>
            <Avatar name="Lena Park" presence={p} ring="var(--isla-desk)" />
          </Cell>
        ))}
      </Group>
    </Stage>
  ),
};
