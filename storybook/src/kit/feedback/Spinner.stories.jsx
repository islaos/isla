// Kit/Spinner stories: the spinner at its sizes, the LoadingBar loop and row placeholders, all on the story clock.
import { Cell, Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { LoadingBar, RowPlaceholder, Spinner } from './Spinner.jsx';

export default {
  title: 'Kit/Spinner',
  component: Spinner,
  parameters: { isla: { end: 2.2 } },
};

export const Loading = {
  render: () => (
    <Stage>
      <Group title="spinner">
        {[16, 20, 28].map((size) => (
          <Cell key={size} label={`${size}`}>
            <Spinner size={size} />
          </Cell>
        ))}
      </Group>
      <Group title="loading bar">
        <Cell label="200 wide">
          <LoadingBar width={200} />
        </Cell>
        <Cell label="320 wide">
          <LoadingBar width={320} />
        </Cell>
      </Group>
      <Group title="row placeholders">
        <OnSheet width={420}>
          <RowPlaceholder />
          <RowPlaceholder lines={[0.38, 0.62]} />
          <RowPlaceholder lines={[0.52, 0.44]} />
        </OnSheet>
      </Group>
      <Hint>
        Everything runs on story time: pause or scrub the timeline and every frame holds. Under reduced motion they
        stand still.
      </Hint>
    </Stage>
  ),
};
