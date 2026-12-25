// The fictional music catalog every media story plays from: artists, albums, singles, playlists and a podcast, each with a generative cover recipe.

// Cover recipes for parts/Cover.jsx: `kind` picks the drawing, `ink` its
// three colours (art, so outside the theme tokens, like a real image).
const covers = {
  correnteza: { kind: 'tide', ink: ['#ff7a59', '#ffcf7a', '#1b2a4a'] },
  quietWeather: { kind: 'pines', ink: ['#c9d6df', '#52616b', '#1e2a32'] },
  glassHorizon: { kind: 'stripes', ink: ['#7f5af0', '#2cb1bc', '#0f1020'] },
  cafeFrio: { kind: 'disc', ink: ['#e8b04a', '#7a3e1d', '#f6e7cf'] },
  weightless: { kind: 'grid', ink: ['#ff5d8f', '#8a5cff', '#14081f'] },
  mareCheia: { kind: 'tide', ink: ['#4cc9f0', '#f1f7b5', '#0b2545'] },
  estrada: { kind: 'road', ink: ['#f72585', '#ffb703', '#10002b'] },
  varanda: { kind: 'disc', ink: ['#90be6d', '#277da1', '#f1faee'] },
  liked: { kind: 'grid', ink: ['#6c63ff', '#c6c1ff', '#1a1640'] },
};

const t = (id, title, artist, album, length) => ({ id, title, artist, album, length });

export const albums = {
  correnteza: {
    id: 'correnteza',
    kind: 'Album',
    title: 'Correnteza',
    artist: 'Maré Alta',
    year: 2024,
    cover: covers.correnteza,
    tracks: [
      t('sal', 'Sal na Pele', 'Maré Alta', 'correnteza', 221),
      t('farol', 'Farol Apagado', 'Maré Alta', 'correnteza', 245),
      t('correnteza', 'Correnteza', 'Maré Alta', 'correnteza', 238),
      t('areia', 'Areia Fina', 'Maré Alta', 'correnteza', 177),
      t('barco', 'Barco de Papel', 'Maré Alta', 'correnteza', 202),
      t('noite', 'Noite Funda', 'Maré Alta', 'correnteza', 280),
      t('vazante', 'Vazante', 'Maré Alta', 'correnteza', 195),
    ],
  },
  quietWeather: {
    id: 'quietWeather',
    kind: 'Album',
    title: 'Quiet Weather',
    artist: 'Hollow Pines',
    year: 2023,
    cover: covers.quietWeather,
    tracks: [
      t('frost', 'First Frost', 'Hollow Pines', 'quietWeather', 214),
      t('lanterns', 'Paper Lanterns', 'Hollow Pines', 'quietWeather', 251),
      t('cloud', 'Low Cloud', 'Hollow Pines', 'quietWeather', 188),
      t('still', 'Stillwater', 'Hollow Pines', 'quietWeather', 302),
      t('kettle', 'Kettle Song', 'Hollow Pines', 'quietWeather', 166),
    ],
  },
  glassHorizon: {
    id: 'glassHorizon',
    kind: 'Album',
    title: 'Glass Horizon',
    artist: 'Lumen Drift',
    year: 2025,
    cover: covers.glassHorizon,
    tracks: [
      t('prism', 'Prism Coast', 'Lumen Drift', 'glassHorizon', 233),
      t('afterglow', 'Afterglow Lane', 'Lumen Drift', 'glassHorizon', 259),
      t('satellite', 'Slow Satellite', 'Lumen Drift', 'glassHorizon', 284),
      t('mirror', 'Mirror Lake', 'Lumen Drift', 'glassHorizon', 207),
    ],
  },
  cafeFrio: {
    id: 'cafeFrio',
    kind: 'Single',
    title: 'Café Frio',
    artist: 'Vera Sol',
    year: 2025,
    cover: covers.cafeFrio,
    tracks: [t('cafe', 'Café Frio', 'Vera Sol', 'cafeFrio', 198)],
  },
  weightless: {
    id: 'weightless',
    kind: 'Single',
    title: 'Weightless',
    artist: 'Nadia Kroll',
    year: 2024,
    cover: covers.weightless,
    tracks: [t('weightless', 'Weightless', 'Nadia Kroll', 'weightless', 226)],
  },
  mareCheia: {
    id: 'mareCheia',
    kind: 'Single',
    title: 'Maré Cheia',
    artist: 'Maré Alta',
    year: 2025,
    cover: covers.mareCheia,
    tracks: [t('mare', 'Maré Cheia', 'Maré Alta', 'mareCheia', 189)],
  },
};

export const tracks = Object.fromEntries(Object.values(albums).flatMap((a) => a.tracks.map((tr) => [tr.id, tr])));

export const coverOf = (trackId) => albums[tracks[trackId]?.album]?.cover;
export const albumOf = (trackId) => albums[tracks[trackId]?.album];

export const playlists = {
  estrada: {
    id: 'estrada',
    kind: 'Playlist',
    title: 'Estrada à noite',
    artist: 'You',
    cover: covers.estrada,
    trackIds: ['farol', 'satellite', 'weightless', 'cafe', 'lanterns', 'noite', 'afterglow', 'mare'],
  },
  liked: {
    id: 'liked',
    kind: 'Playlist',
    title: 'Liked Songs',
    artist: 'You',
    cover: covers.liked,
    trackIds: ['sal', 'cafe', 'weightless', 'still', 'prism'],
  },
};

export const podcast = {
  id: 'varanda',
  kind: 'Podcast',
  title: 'Conversa de varanda',
  artist: 'Two neighbours talk',
  cover: covers.varanda,
};

export const artists = {
  'Maré Alta': {
    name: 'Maré Alta',
    listeners: '412,880 monthly listeners',
    albums: ['correnteza'],
    singles: ['mareCheia'],
    top: ['sal', 'farol', 'mare', 'noite'],
  },
  'Hollow Pines': {
    name: 'Hollow Pines',
    listeners: '98,204 monthly listeners',
    albums: ['quietWeather'],
    singles: [],
    top: ['still', 'frost'],
  },
  'Lumen Drift': {
    name: 'Lumen Drift',
    listeners: '1,204,377 monthly listeners',
    albums: ['glassHorizon'],
    singles: [],
    top: ['satellite', 'prism'],
  },
};

// An artist's portrait: their first album's cover recipe, drawn round.
export const artistCover = (name) => albums[artists[name]?.albums[0]]?.cover ?? covers.liked;

// m:ss, tabular.
export const clockOf = (seconds) => {
  const s = Math.max(0, Math.floor(seconds));
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
};

// "7 songs, 32 min" for a list of track ids.
export function factsOf(ids) {
  const total = ids.reduce((sum, id) => sum + (tracks[id]?.length ?? 0), 0);
  return `${ids.length} ${ids.length === 1 ? 'song' : 'songs'}, ${Math.round(total / 60)} min`;
}
