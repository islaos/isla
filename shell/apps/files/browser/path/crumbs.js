// The path bar's local crumbs: Home (or /) and each folder below it.
.pragma library

function local(path, home) {
    const underHome = path === home || path.startsWith(home + "/");
    const base = underHome
        ? {
              name: qsTrId("files.crumbs.home"),
              path: home,
          }
        : {
              name: "/",
              path: "/",
          };
    const list = [base];
    let at = base.path === "/" ? "" : base.path;
    for (const part of (underHome ? path.slice(home.length) : path).split("/")) {
        if (part === "") continue;
        at += "/" + part;
        list.push({
            name: part,
            path: at,
        });
    }
    return list;
}
