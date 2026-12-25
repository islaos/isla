// The view side of the dev IPC state dump: the browser, the playing track and the view mode.
.pragma library

function browserState(b) {
    if (!b) return null;
    var page = b.page;
    var list = b.list;
    return {
        section: b.section,
        filter: b.filter === undefined ? null : b.filter,
        depth: b.depth,
        query: b.query,
        inField: b.inField,
        selected: b.selected,
        selectedTitle: b.selectedRow ? b.selectedRow.title : "",
        rows: b.rows ? b.rows.length : 0,
        scrollY: list ? Math.round(list.offset()) : 0,
        first: list ? list.first : 0,
        last: list ? list.last : 0,
        key: list && list.window ? list.window.key : "",
        bones: b.rows
            ? b.rows.filter(function (r) {
                  return r.kind === "bone";
              }).length
            : 0,
        page: page
            ? {
                  kind: page.kind,
                  title: page.title,
                  loading: page.loading,
                  error: page.error,
                  sort: page.sort,
                  total: page.total,
                  progress: page.progress,
              }
            : null,
    };
}

function trackState(t) {
    return t
        ? {
              id: t.id,
              title: t.title,
              artists: t.artists,
              album: t.album,
              image: t.image,
              durationMs: t.durationMs,
              kind: t.kind || null,
          }
        : null;
}

function viewState(v) {
    return {
        mode: v ? v.mode : null,
        size: v ? [Math.round(v.preferredWidth), Math.round(v.preferredHeight)] : null,
        radius: v ? v.outerRadius : null,
        devicesOpen: v && v.devicesOpen !== undefined ? v.devicesOpen : null,
        browser: browserState(v ? v.browserView : null),
    };
}
