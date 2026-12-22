// The visitor's choice about framebudget's performance report, kept in localStorage, and its switch on /privacy.
const KEY = 'islaos-share';
const i18n = (key) => window.I18N.t(key);

function refused() {
  try {
    return localStorage.getItem(KEY) === 'off';
  } catch {
    return false;
  }
}

function remember(off) {
  try {
    if (off) localStorage.setItem(KEY, 'off');
    else localStorage.removeItem(KEY);
  } catch {
    /* storage may be off: the choice holds for this page only */
  }
}

// What configure() takes: sharing on, unless this browser said no.
export function shareOption() {
  return refused() ? null : true;
}

// Shows the switch on /privacy (hidden without this module) and applies a change at once, a report
// already armed for this page included.
export function wireShareToggle(budget) {
  const box = document.querySelector('[data-share]');
  if (!box) return;
  const button = box.querySelector('[data-share-toggle]');
  const status = box.querySelector('[data-share-status]');
  const render = () => {
    const off = refused();
    button.textContent = i18n(off ? 'priv.shareOn' : 'priv.shareOff');
    button.setAttribute('aria-pressed', off ? 'true' : 'false');
    status.textContent = i18n(off ? 'priv.sharedNo' : 'priv.sharedYes');
  };
  button.addEventListener('click', () => {
    remember(!refused());
    budget.configure({ share: shareOption() });
    render();
  });
  box.hidden = false;
  render();
}
