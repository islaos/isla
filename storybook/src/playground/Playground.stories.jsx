// The whole of Isla in one clickable island on a desktop: the hub and its apps, the launcher, notifications, Control center and Settings.
import { Playground } from './Playground.jsx';

export default {
  title: 'Playground/Island',
  component: Playground,
  parameters: { layout: 'fullscreen', isla: { timeline: false, end: 3600 } },
};

export const Island = { render: () => <Playground /> };
