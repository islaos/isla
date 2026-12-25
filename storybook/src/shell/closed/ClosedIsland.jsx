// The island at rest: RestRow inside the island body, its width tweened with the rows (320 ms OutCubic, as MediaSlot) and the body following it frame by frame.
import { useIslaTheme } from '../../theme/IslaTheme.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { fixedTweenAt } from '../../pill/motion/tween.js';
import { Island, islandAt } from '../launch/Island.jsx';
import { restSpec, restWidth } from './rest-model.js';
import { RestRow } from './RestRow.jsx';

// The rest size at `t`: the width tween of every target the history set.
export function restSizeAt(history, family, clock) {
  const widths = changesOf(history, (st) => restWidth(st, family, clock));
  return (t) => ({
    activity: 'pager',
    w: fixedTweenAt(widths, t, restSpec.widthMs),
    h: restSpec.height,
    r: restSpec.radius,
  });
}

// `history`, `time`, `state` from useHistory; `clock` the time shown;
// `onHover(bool)` and `onPick(id)` for the Interactive story.
export function ClosedIsland({ history, time, state, clock, onHover, onPick, onPress }) {
  const { fonts } = useIslaTheme();
  const size = restSizeAt(history, fonts.font, clock);
  const body = islandAt(history, time, (_st, t) => size(t));
  const props = {
    onPointerEnter: onHover ? () => onHover(true) : undefined,
    onPointerLeave: onHover ? () => onHover(false) : undefined,
    onClick: onPress,
  };
  return (
    <Island body={body} label="Isla, at rest" bodyProps={props}>
      <RestRow history={history} time={time} state={state} clock={clock} onPick={onPick} />
    </Island>
  );
}
