// The themes demo's theme file: an editable Dusk JSON that applies as you type, the last good theme kept on errors.
(function () {
  'use strict';

  const S = window.IslaSite;
  const { h } = window.Isla;

  // `api.onFile(theme)` takes each valid edit; `api.mode()` is the mode
  // shown and `api.last()` the name of the theme the island keeps.
  function themeFileEditor(api) {
    const label = h('label', 'th-label', '~/.config/isla/themes/dusk.json');
    const editor = h('textarea', 'th-code');
    editor.id = label.htmlFor = 'th-file';
    editor.rows = 12;
    editor.spellcheck = false;
    editor.setAttribute('autocapitalize', 'off');
    editor.setAttribute('autocomplete', 'off');
    editor.value = S.Themes.DUSK;
    const status = h('p', 'th-status', 'Change a color: every valid edit applies at once, as saving the file does.');
    status.id = 'th-file-status';
    status.setAttribute('aria-live', 'polite');
    editor.setAttribute('aria-describedby', status.id);
    const reset = h('button', 'link-btn', 'Reset the file');
    reset.type = 'button';

    function say(text, bad) {
      status.textContent = text;
      status.classList.toggle('is-bad', Boolean(bad));
      editor.setAttribute('aria-invalid', bad ? 'true' : 'false');
    }

    function apply() {
      const next = S.themeFile(editor.value);
      if (!next.ok) return say(`${next.notes.join(' ')} The island keeps the last good ${api.last()}.`, true);
      api.onFile(next);
      const elsewhere = next.variant === api.mode() ? '' : ` It is a ${next.variant} theme, so it shows when the appearance is ${next.variant}.`;
      say(`Saved: ${next.name} applies at once.${elsewhere} ${next.notes.join(' ')}`.trim(), false);
    }

    editor.addEventListener('input', apply);
    reset.addEventListener('click', () => {
      editor.value = S.Themes.DUSK;
      apply();
    });
    return h('div', 'th-col th-file', [label, editor, status, reset]);
  }

  S.themeFileEditor = themeFileEditor;
})();
