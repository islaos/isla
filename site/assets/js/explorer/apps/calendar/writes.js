// Calendar's writes from the view (CalendarStore's create, update, rsvp, remove, join) with their toasts, and the delete sheet (DeleteSheet.qml).
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const K = window.IslaParts.appKit;
  const D = window.IslaParts.calDates;

  // SheetCard.qml over the app: the glyph, the question, the event, Cancel and Delete.
  function deleteSheet(v, ui) {
    const card = h('div', 'cx-card');
    const el = h('div', 'cx-scrim', card);
    el.hidden = true;
    el.addEventListener('click', (e) => { if (e.target === el) close(); });
    function close() {
      if (el.hidden) return false;
      el.hidden = true;
      ui.focusKeys();
      return true;
    }
    function open(ev) {
      const host = ev.attendees.find((p) => p.organizer);
      const organizer = !ev.attendees.length || (host && host.self);
      const text = organizer ? 'It leaves the ' + ev.calendar + ' calendar of ' + ev.account + ', on every device.'
        : 'You were invited by ' + (host ? D.first(host.name) : 'someone else') + '. Deleting removes it from your calendar and replies No.';
      const bar = h('i', 'cx-bar');
      bar.style.setProperty('--tone', ev.color);
      const del = K.pill({ danger: true, glyph: 'delete_outline', text: 'Delete', onClick: () => {
        close();
        const r = v.store.remove(ev.id);
        v.state.selectedId = v.state.mode === 'agenda' ? v.defaultSelection() : '';
        ui.render();
        ui.toast.show(r.text, 'Undo', r.undo);
      } });
      card.replaceChildren(
        h('span', 'cx-glyph', glyph('delete_outline')),
        h('b', 'cx-title', 'Delete "' + ev.title + '"?'),
        h('p', 'cx-text', text),
        h('div', 'cx-event', [bar, h('span', null, [h('b', null, ev.title), h('span', null, D.dayLabel(ev.start, new Date()) + ', ' + D.span(ev))])]),
        h('div', 'cx-acts', [K.pill({ ghost: true, text: 'Cancel', onClick: close }), del])
      );
      card.setAttribute('role', 'alertdialog');
      card.setAttribute('aria-label', 'Delete "' + ev.title + '"?');
      el.hidden = false;
      del.focus({ preventScroll: true });
    }
    return { el, open, close };
  }

  function writes(v, ui) {
    const sheet = deleteSheet(v, ui);
    return {
      sheet,
      join(id) {
        const text = v.store.join(id);
        if (text) ui.toast.show(text);
      },
      rsvp(id, response) {
        ui.toast.show(v.store.rsvp(id, response));
      },
      create(draft) {
        const r = v.store.create(draft);
        v.state.pane = 'detail';
        v.select(r.event.id);
        ui.toast.show(r.text);
        ui.focusKeys();
      },
      update(id, draft) {
        const text = v.store.update(id, draft);
        v.state.pane = 'detail';
        v.select(id);
        ui.toast.show(text);
        ui.focusKeys();
      },
      edit() {
        const ev = v.store.find(v.state.selectedId);
        if (ev && !ev.readOnly) v.compose('form', { id: ev.id });
      },
      remove() {
        const ev = v.store.find(v.state.selectedId);
        if (ev && !ev.readOnly) sheet.open(ev);
      },
      toast: (text) => ui.toast.show(text),
    };
  }

  window.IslaParts.calWrites = writes;
})();
