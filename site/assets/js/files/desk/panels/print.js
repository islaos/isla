// The Desk's print sheet: network printers, what each supports, and one live job per file.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { glyph, h, reduced } = window.Isla;
  const { K, button } = FX;

  const PRINTERS = [
    { id: 'laser', name: 'Office laser printer', state: 'Ready', color: false, duplex: true, paper: ['A4', 'Letter', 'A5'] },
    { id: 'photo', name: 'Studio photo printer', state: 'Ready', color: true, duplex: false, paper: ['A4', '10 x 15 cm', '13 x 18 cm'] },
  ];

  FX.deskPrint = (desk) => {
    const { say, sheetLayer } = desk;

    // PrintSheet.qml: printers over IPP, what the chosen one supports, one
    // job per file, then each job's state until it ends.
    function openPrint(list) {
      if (!list.length) return say('Pick a PDF, an image or a text file to print.');
      const opt = { printer: 0, copies: 1, range: false, pages: '', color: 'Black and white', sides: 'Two-sided', paper: 'A4', quality: 'Normal' };
      const jobsBox = h('div', 'fd-pjobs');
      const body = h('div', 'fd-print-body');
      const node = h('div', 'fd-sheet fd-print', [
        h('div', 'fd-print-head', [
          glyph('printer', 'fd-print-g'),
          h('h3', null, list.length === 1 ? 'Print ' + list[0].name : `Print ${list.length} files`),
          button('fd-icon', glyph('close'), 'Close', () => desk.closeSheet(true)),
        ]),
        body,
        jobsBox,
      ]);
      const seg = (label, values, key, disabled) => {
        const wrap = h('div', 'fd-segctl');
        wrap.setAttribute('role', 'radiogroup');
        wrap.setAttribute('aria-label', label);
        values.forEach((v) => {
          const b = button('fd-segctl-b', v, null, () => {
            opt[key] = v;
            draw();
          });
          b.setAttribute('role', 'radio');
          b.setAttribute('aria-checked', opt[key] === v ? 'true' : 'false');
          if (disabled && disabled.includes(v)) b.disabled = true;
          wrap.append(b);
        });
        return wrap;
      };
      const row = (label, control) => h('div', 'fd-prow', [h('span', 'fd-prow-label', label), control]);
      function draw() {
        const p = PRINTERS[opt.printer];
        if (!p.color) opt.color = 'Black and white';
        if (!p.duplex) opt.sides = 'One-sided';
        if (!p.paper.includes(opt.paper)) opt.paper = p.paper[0];
        const printer = h('select', 'fd-select');
        printer.setAttribute('aria-label', 'Printer');
        PRINTERS.forEach((x, i) => {
          const o = h('option', null, `${x.name}, ${x.state.toLowerCase()}`);
          o.value = i;
          o.selected = i === opt.printer;
          printer.append(o);
        });
        printer.addEventListener('change', () => {
          opt.printer = Number(printer.value);
          draw();
          body.querySelector('.fd-select').focus({ preventScroll: true });
        });
        const copies = h('div', 'fd-stepper', [
          button('fd-icon', glyph('minus'), 'Fewer copies', () => {
            opt.copies = Math.max(1, opt.copies - 1);
            draw();
          }),
          h('b', null, String(opt.copies)),
          button('fd-icon', glyph('plus'), 'More copies', () => {
            opt.copies = Math.min(99, opt.copies + 1);
            draw();
          }),
        ]);
        const pages = h('div', 'fd-prange', seg('Pages', ['All', 'Range'], 'pagesMode'));
        if (opt.pagesMode === 'Range') {
          const field = h('input', 'fd-field');
          field.placeholder = 'e.g. 1-3, 5';
          field.value = opt.pages;
          field.setAttribute('aria-label', 'Use page numbers like 1-3, 5');
          field.addEventListener('input', () => (opt.pages = field.value));
          pages.append(field);
        }
        const paperSel = h('select', 'fd-select fd-select-sm');
        paperSel.setAttribute('aria-label', 'Paper');
        p.paper.forEach((x) => {
          const o = h('option', null, x);
          o.selected = x === opt.paper;
          paperSel.append(o);
        });
        paperSel.addEventListener('change', () => (opt.paper = paperSel.value));
        body.replaceChildren(
          row('Printer', printer),
          row('Copies', copies),
          row('Pages', pages),
          row('Color', seg('Color', ['Color', 'Black and white'], 'color', p.color ? null : ['Color'])),
          row('Sides', seg('Sides', ['One-sided', 'Two-sided'], 'sides', p.duplex ? null : ['Two-sided'])),
          row('Paper', paperSel),
          row('Quality', seg('Quality', ['Draft', 'Normal', 'High'], 'quality')),
          h('div', 'fd-sheet-actions', [
            button('fd-pillbtn', 'Close', null, () => desk.closeSheet(true)),
            button('fd-pillbtn is-accent', [glyph('printer'), list.length === 1 ? 'Print' : `Print ${list.length}`], null, () => print()),
          ])
        );
      }
      opt.pagesMode = 'All';
      function print() {
        const p = PRINTERS[opt.printer];
        const jobs = list.map((f) => ({ file: f, name: f.name, state: 'Sending', pages: f.pages || 1, page: 0, cancelled: false }));
        const drawJobs = () => {
          jobsBox.replaceChildren(
            h('span', 'fd-pjobs-title', 'Jobs on ' + p.name),
            ...jobs.map((j) => {
              const fill = h('span', 'i-bar-fill');
              const total = j.pages * opt.copies;
              fill.style.width = (j.state === 'Printed' ? 1 : j.page / total) * 100 + '%';
              const live = !['Printed', 'Canceled'].includes(j.state);
              return h('div', 'fd-pjob', [
                glyph(K(j.file).g, 'fd-pjob-g'),
                h('span', 'fd-pjob-text', [h('b', null, j.name), h('span', null, j.state === 'Printing' ? `Printing page ${j.page} of ${total}` : j.state)]),
                h('span', 'i-bar fd-pjob-bar', fill),
                live
                  ? button('fd-pillbtn fd-pillbtn-sm', 'Cancel job', null, () => {
                      j.cancelled = true;
                      j.state = 'Canceled';
                      drawJobs();
                      say(`Canceled ${j.name}.`);
                    })
                  : glyph(j.state === 'Printed' ? 'check' : 'close', 'fd-pjob-end'),
              ]);
            })
          );
        };
        drawJobs();
        say(`Sent to ${p.name} over IPP: ${opt.copies} ${opt.copies === 1 ? 'copy' : 'copies'}, ${opt.color.toLowerCase()}, ${opt.sides.toLowerCase()}, ${opt.paper}.`);
        const tick = (j) => {
          if (j.cancelled || !sheetLayer.contains(jobsBox)) return;
          const total = j.pages * opt.copies;
          if (j.state === 'Sending') j.state = 'Waiting';
          else if (j.state === 'Waiting') j.state = 'Printing';
          else if (j.state === 'Printing') {
            j.page++;
            if (j.page >= total) j.state = 'Printed';
          }
          drawJobs();
          if (j.state === 'Printed') return say(`Printed ${j.name}.`);
          setTimeout(() => tick(j), reduced() ? 300 : 700);
        };
        jobs.forEach((j, i) => setTimeout(() => tick(j), 500 + i * 400));
      }
      draw();
      desk.sheet('print', node);
      say(`Print: ${PRINTERS.length} network printers found, the default first. Options follow what the printer supports.`);
    }

    Object.assign(desk, { openPrint });
  };
})();
