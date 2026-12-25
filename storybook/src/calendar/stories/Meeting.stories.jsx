// Apps/Calendar/Meeting stories: the reminder banner, the card while the call is about to start, and the card during the call.
import { CalendarStory, still } from '../CalendarStory.jsx';

export default {
  title: 'Apps/Calendar/Meeting',
  component: CalendarStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

export const Reminder = still(
  { view: 'reminder', minutes: 10 * 60 + 50 },
  'Ten minutes before: the island as the notification banner, Join one press away.',
  160,
);
export const Waiting = still(
  { view: 'waiting', minutes: 10 * 60 + 58, meeting: { id: 'review', left: 108, at: 0 } },
  'About to start: the countdown ticks in story time, the devices are set before joining.',
  400,
);
export const WaitingMuted = still(
  {
    view: 'waiting',
    minutes: 10 * 60 + 58,
    meeting: { id: 'review', left: 108, at: 0 },
    devices: { mic: false, cam: true, share: false },
  },
  'Microphone off and camera on before joining.',
  400,
);
export const Call = still(
  { view: 'call', minutes: 11 * 60 + 12, meeting: { id: 'review', elapsed: 724, at: 0, speaking: 'ines' } },
  'In the call: the speaker ringed, the elapsed time, and Leave as a labelled red capsule.',
  320,
);
export const CallSharing = still(
  {
    view: 'call',
    minutes: 11 * 60 + 12,
    meeting: { id: 'review', elapsed: 1480, at: 0, speaking: 'tomas' },
    devices: { mic: false, cam: false, share: true },
  },
  'Muted and sharing the screen.',
  320,
);
