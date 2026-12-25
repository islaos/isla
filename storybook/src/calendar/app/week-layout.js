// The week grid's geometry: the hours it spans, pixels per hour, and lanes for events that overlap in a day, so no block hides another.
// calendar-final SPEC (week): 40 px an hour, a 44 px gutter, a 38 px day
// header. Proposed: 08:00 to 21:00 on screen (it was 07:00 to 23:00 with
// a scroll), the all day row 28 only when the week has one.
export const weekSpec = {
  from: 8,
  to: 21,
  hour: 40,
  gutter: 44,
  header: 38,
  allDay: 28,
  blockGap: 2,
  minBlock: 18,
  lanePad: 2,
};

export const yOf = (minutes) => ((minutes - weekSpec.from * 60) / 60) * weekSpec.hour;

const overlaps = (a, b) => a.start < b.end && b.start < a.end;

// Each timed event of a day with its `lane` and the `lanes` of the group
// it overlaps with: greedy, in start order.
export function lanesOf(dayEvents) {
  const timed = dayEvents.filter((e) => !e.allDay).sort((a, b) => a.start - b.start || b.end - a.end);
  const ends = [];
  const placed = timed.map((e) => {
    let lane = ends.findIndex((end) => end <= e.start);
    if (lane < 0) lane = ends.length;
    ends[lane] = e.end;
    return { event: e, lane };
  });
  return placed.map((p) => {
    const group = placed.filter((q) => overlaps(q.event, p.event));
    return { ...p, lanes: Math.max(...group.map((q) => q.lane)) + 1 };
  });
}
