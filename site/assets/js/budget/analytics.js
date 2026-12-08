// Google Analytics 4: page views, one event per link or button click, the waitlist funnel, and the switch on /privacy.
//
// On unless the browser sends Global Privacy Control or the visitor turns it off on /privacy (localStorage
// `analytics` = `off`). gtag.js loads only once the page has loaded and gone idle, so it never competes with
// the first paint or framebudget's benchmark. Classic scripts send their own events through
// window.IslaAnalytics.track (the waitlist funnel, site/waitlist.js). Never send an email or any other
// personal data: Google's policy forbids it. Its origins are allowed in the CSP (build.sh, write_headers).

// The GA4 measurement ID, the one place it lives.
export const GA_MEASUREMENT_ID = 'G-4GY7NL5C2L';

const OPT_OUT_KEY = 'analytics';

// Analytics runs unless this browser opted out or sends Global Privacy Control.
function tracking() {
  if (navigator.globalPrivacyControl) return false;
  try {
    return localStorage.getItem(OPT_OUT_KEY) !== 'off';
  } catch {
    return true;
  }
}

// gtag.js reads the Arguments object, not an array, from the data layer, so this cannot take rest parameters.
function gtag(command, target, params) {
  window.dataLayer = window.dataLayer || [];
  window.dataLayer.push(arguments);
}

// Where on the page a click happened, for the `location` parameter: the page's landmarks, or a feature's id.
function areaOf(el) {
  if (el.closest('#topisla')) return 'chapters';
  if (el.closest('header.bezel')) return 'header';
  if (el.closest('footer.foot')) return 'footer';
  if (el.closest('#waitlist')) return 'waitlist';
  if (el.closest('#explorer')) return 'demo';
  if (el.closest('.hero')) return 'hero';
  if (el.closest('.outro')) return 'outro';
  if (el.closest('main.policy')) return 'policy';
  const section = el.closest('main section[id]');
  if (section) return section.id;
  return el.closest('main') ? 'main' : 'page';
}

function labelOf(el) {
  const text = el.getAttribute('aria-label') || el.textContent || el.getAttribute('title') || '';
  return text.replace(/\s+/g, ' ').trim().slice(0, 100);
}

// The event's name and parameters for a clicked link or button; a `data-track` attribute names the event.
function clickEvent(target) {
  const params = { link_text: labelOf(target), location: areaOf(target), page_path: window.location.pathname };
  let name = target.dataset.track;
  if (target instanceof HTMLAnchorElement) {
    const url = new URL(target.href, window.location.href);
    const external = url.origin !== window.location.origin;
    params.link_url = external ? url.href : url.pathname + url.hash;
    params.link_domain = url.hostname;
    name = name || (external ? 'outbound_link_click' : 'internal_link_click');
  } else {
    if (target.id) params.button_id = target.id;
    const pressed = target.getAttribute('aria-pressed');
    if (pressed) params.button_state = pressed;
    name = name || 'button_click';
  }
  return { name, params };
}

function onClick(event) {
  const target = event.target instanceof Element ? event.target.closest('a[href], button') : null;
  if (!target || !tracking()) return;
  const { name, params } = clickEvent(target);
  // `beacon` keeps the hit alive when the click navigates away.
  gtag('event', name, { ...params, transport_type: 'beacon' });
}

// Sends one named event, unless analytics is off. Callers pass no personal data.
export function track(name, params = {}) {
  if (!tracking()) return;
  gtag('event', name, { ...params, page_path: window.location.pathname });
}

let mounted = false;

// Queues the GA config now and loads gtag.js once the page is idle.
export function mountAnalytics() {
  if (mounted || !tracking()) return;
  mounted = true;
  gtag('js', new Date());
  gtag('config', GA_MEASUREMENT_ID);
  document.addEventListener('click', onClick, { capture: true, passive: true });
  const load = () => {
    const script = document.createElement('script');
    script.async = true;
    script.src = `https://www.googletagmanager.com/gtag/js?id=${GA_MEASUREMENT_ID}`;
    document.head.append(script);
  };
  const idle = () => ('requestIdleCallback' in window ? requestIdleCallback(load, { timeout: 3000 }) : setTimeout(load, 1500));
  if (document.readyState === 'complete') idle();
  else addEventListener('load', idle, { once: true });
}

// Turns analytics on or off for this browser, now and on later visits.
function setTracking(on) {
  try {
    if (on) localStorage.removeItem(OPT_OUT_KEY);
    else localStorage.setItem(OPT_OUT_KEY, 'off');
  } catch {
    /* storage may be off: the choice holds for this page only */
  }
  // GA's documented kill switch: gtag stops sending for this property at once.
  window[`ga-disable-${GA_MEASUREMENT_ID}`] = !on;
  if (on) mountAnalytics();
}

// Shows the switch on /privacy (hidden without this module); under Global Privacy Control it says so instead.
export function wireAnalyticsToggle() {
  const box = document.querySelector('[data-analytics]');
  if (!box) return;
  const button = box.querySelector('[data-analytics-toggle]');
  const status = box.querySelector('[data-analytics-status]');
  const render = () => {
    const gpc = Boolean(navigator.globalPrivacyControl);
    const off = !tracking();
    button.hidden = gpc;
    button.textContent = off ? 'Turn analytics on' : 'Turn analytics off';
    button.setAttribute('aria-pressed', off ? 'true' : 'false');
    status.textContent = gpc
      ? 'Your browser sends Global Privacy Control, so this browser sends no analytics.'
      : off
        ? 'This browser sends no analytics.'
        : 'This browser sends analytics.';
  };
  button.addEventListener('click', () => {
    setTracking(!tracking());
    render();
  });
  box.hidden = false;
  render();
}
