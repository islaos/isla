// The visitor's desk: the same island over the painted wallpaper, a hint bar instead of the developer panel, and a theme the embedding page can set. The landing page embeds it (`iframe.html?id=playground-demo--demo&viewMode=story`).
import { Playground } from './Playground.jsx';

export default {
  title: 'Playground/Demo',
  component: Playground,
  parameters: { layout: 'fullscreen', isla: { timeline: false, end: 3600 } },
};

export const Demo = { render: () => <Playground demo /> };
