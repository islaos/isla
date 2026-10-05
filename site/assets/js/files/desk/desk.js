// The Desk, Isla Files' window grown out of the pill: adds `Isla.Views.files`, built from the parts in desk/.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { Views } = window.Isla;
  const { Store } = FX;

  // Each part adds its functions to `desk`; parts call each other through it.
  const PARTS = ['deskListing', 'deskSelection', 'deskRender', 'deskOperations', 'deskTransfer', 'deskShelf', 'deskMenu', 'deskSheet', 'deskPrint', 'deskScan', 'deskSearch', 'deskPathBar', 'deskKeys'];

  Views.files = (d) => {
    const desk = FX.deskFrame(d);
    PARTS.forEach((part) => FX[part](desk));
    Store.listeners.add(() => {
      if (desk.state.search) desk.runSearch();
    });
    desk.render();
    return FX.deskDemo(desk);
  };
})();
