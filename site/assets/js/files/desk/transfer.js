// The Desk's jobs: the job strip, moves and copies with byte progress, and the name clash sheet.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { glyph, h, reduced } = window.Isla;
  const { Store, button, fmtSize, thumb } = FX;

  FX.deskTransfer = (desk) => {
    const { state, say, jobsEl } = desk;

    // JobStrip.qml: one line per job with a progress bar and Cancel;
    // finished jobs linger a moment, then go.
    function runJob(job) {
      job.id = FX.nextUid();
      job.progress = job.done ? 1 : 0;
      state.jobs.push(job);
      renderJobs();
      if (job.done) setTimeout(() => sweep(job), 2600);
      return job;
    }
    function sweep(job) {
      state.jobs = state.jobs.filter((j) => j !== job);
      renderJobs();
    }
    function renderJobs() {
      jobsEl.replaceChildren(
        ...state.jobs.map((job) => {
          const fill = h('span', 'i-bar-fill');
          fill.style.width = job.progress * 100 + '%';
          const cancel = job.done
            ? glyph('check', 'fd-job-done')
            : button('fd-job-cancel', glyph('close'), 'Cancel ' + job.label, () => {
                job.cancelled = true;
              });
          return h('div', 'fd-job' + (job.done ? ' is-done' : ''), [h('span', 'fd-job-label', job.label), h('span', 'i-bar fd-job-bar', fill), cancel]);
        })
      );
    }

    // A clash asks first: the name to use, or null to skip the file.
    async function settle(node, clash, dir) {
      const choice = await askConflict(node, clash, dir);
      if (choice === 'skip') return null;
      if (choice === 'both') return Store.freeName(dir, node.name);
      if (choice === 'replace') {
        Store.detach(clash);
        state.shelf = state.shelf.filter((s) => s !== clash);
      }
      return node.name;
    }
    // Bytes trickle across; a rename within one disk is instant.
    async function trickle(run, node) {
      const { job } = run;
      const steps = reduced() ? 1 : 6;
      for (let s = 1; s <= steps && !job.cancelled; s++) {
        await new Promise((r) => setTimeout(r, 90));
        job.progress = Math.min(1, (run.done + ((node.size || 0) * s) / steps) / run.total);
        job.label = `${run.verb} ${run.list.length === 1 ? node.name : run.list.length + ' files'}, ${fmtSize(run.done + ((node.size || 0) * s) / steps)} of ${fmtSize(run.total)}`;
        renderJobs();
      }
    }
    function land(run, node, name) {
      run.done += node.size || 0;
      let placed = node;
      if (run.copy) placed = Object.assign({}, node, { name, t: FX.tick(), when: 'Now' });
      else {
        Store.detach(node);
        node.name = name;
      }
      placed.fresh = true;
      Store.put(run.dir, placed);
      run.moved.push(placed);
      Store.changed();
    }
    // Moves (or copies) `list` into `dir` as one job with byte progress.
    // Name clashes stop the job and ask: replace, skip or keep both.
    async function transfer(list, dir, copy) {
      const verb = copy ? 'Copying' : 'Moving';
      const total = list.reduce((n, x) => n + (x.size || 0), 0) || 1;
      const job = runJob({ label: `${verb} ${list.length === 1 ? list[0].name : list.length + ' files'} to ${dir.parent ? dir.name : 'Home'}` });
      const run = { list, dir, copy, verb, total, job, moved: [], done: 0 };
      for (const node of list) {
        if (job.cancelled) break;
        let name = node.name;
        const clash = Store.has(dir, name);
        if (clash && clash !== node) {
          name = await settle(node, clash, dir);
          if (name === null) continue;
        }
        await trickle(run, node);
        if (job.cancelled) break;
        land(run, node, name);
      }
      const moved = run.moved;
      job.done = true;
      job.progress = 1;
      job.label = job.cancelled ? 'Cancelled. What was already done stays done.' : `${copy ? 'Copied' : 'Moved'} ${moved.length} ${moved.length === 1 ? 'file' : 'files'} to ${dir.parent ? dir.name : 'Home'}`;
      renderJobs();
      setTimeout(() => sweep(job), 2600);
      return moved;
    }
    function askConflict(node, clash, dir) {
      return new Promise((resolve) => {
        const pick = (choice) => {
          desk.answerSheet();
          resolve(choice);
        };
        const side = (n, label) =>
          h('div', 'fd-clash', [h('span', 'fd-clash-thumb', thumb(n)), h('span', 'fd-clash-text', [h('b', null, label), h('span', null, `${fmtSize(n.size)}, ${n.when}`)])]);
        desk.sheet(
          'conflict',
          h('div', 'fd-sheet fd-conflict', [
            h('h3', null, `${node.name} is already in ${dir.name}`),
            h('p', null, 'Replace the one there, skip this file, or keep both under a new name.'),
            h('div', 'fd-clashes', [side(clash, 'The one in ' + dir.name), side(node, 'The one being moved')]),
            h('div', 'fd-sheet-actions', [
              button('fd-pillbtn', 'Skip', null, () => pick('skip')),
              button('fd-pillbtn', 'Keep both', null, () => pick('both')),
              button('fd-pillbtn is-accent', 'Replace', null, () => pick('replace')),
            ]),
          ]),
          () => pick('skip'),
          () => resolve('skip')
        );
        say(`${node.name} is already in ${dir.name}. Replace it, skip it, or keep both.`);
      });
    }

    Object.assign(desk, { runJob, renderJobs, transfer });
  };
})();
