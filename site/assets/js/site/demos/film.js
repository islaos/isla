// The film slot: loads the real shell's recording lazily as a muted loop, or leaves the poster alone.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $ } = window.IslaSite;
  const frame = $('#film-frame');
  const src = frame && frame.dataset.video;
  // No recording yet: the figure is the brand poster and nothing else.
  if (!src) return;

  const poster = $('.film-poster', frame);
  const caption = $('.film-caption', frame);
  let video = null;
  let button = null;
  let inView = false;

  function build() {
    video = document.createElement('video');
    video.className = 'film-video';
    video.muted = true;
    video.loop = true;
    video.playsInline = true;
    video.preload = 'metadata';
    video.poster = poster.currentSrc || poster.src;
    video.setAttribute('aria-label', frame.dataset.caption || 'A screen recording of Isla');
    const source = document.createElement('source');
    source.src = src;
    source.type = frame.dataset.videoType || 'video/mp4';
    video.append(source);
    frame.append(video);
    caption.textContent = frame.dataset.caption || '';
    caption.hidden = !caption.textContent;
    // Reduced motion never starts it alone: a button plays and pauses it.
    button = document.createElement('button');
    button.type = 'button';
    button.className = 'btn btn-quiet film-play';
    button.addEventListener('click', () => (video.paused ? video.play() : video.pause()));
    video.addEventListener('play', label);
    video.addEventListener('pause', label);
    frame.append(button);
    label();
    sync();
  }
  function label() {
    button.textContent = video.paused ? 'Play the recording' : 'Pause the recording';
    button.hidden = !reduced() && !video.paused;
  }
  // Plays while on screen unless motion is reduced; always pauses off screen.
  function sync() {
    if (!video) return;
    if (!inView) video.pause();
    else if (!reduced()) video.play().catch(() => label());
    label();
  }

  new IntersectionObserver(
    ([entry]) => {
      if (entry.isIntersecting && !video) build();
    },
    { rootMargin: '400px 0px' }
  ).observe(frame);
  new IntersectionObserver(
    ([entry]) => {
      inView = entry.isIntersecting;
      sync();
    },
    { threshold: 0.25 }
  ).observe(frame);
  window.matchMedia('(prefers-reduced-motion: reduce)').addEventListener('change', (e) => {
    if (video && e.matches) video.pause();
    sync();
  });
})();
