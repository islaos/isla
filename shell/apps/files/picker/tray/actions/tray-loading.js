// Picker tray loading: starting a request and listing a place or folder into the controller.
.import "../tray-logic.js" as Logic

// A new request: fresh picks, the filter on, and the first place with
// something to take: the shelf, else recent files, else Pictures.
function begin(ctrl, files) {
    ctrl.look.hide();
    ctrl.types = Logic.acceptedTypes(ctrl.request);
    ctrl.selected = [];
    ctrl.showAll = false;
    ctrl.stack = [];
    ctrl.cursor = 0;
    ctrl.error = "";
    if (ctrl.shelfMatches.length > 0) {
        ctrl.go("shelf");
        return;
    }
    ctrl.place = "recent:";
    ctrl.raw = [];
    ctrl.loading = true;
    const asked = ctrl.request;
    files.request(
        "recents",
        {
            limit: 200,
            sort: ctrl.newest,
        },
        (ok, result) => {
            if (ctrl.request !== asked || ctrl.folder !== "recent:") return;
            ctrl.loading = false;
            if (ok && result.entries.some((e) => !e.dir && ctrl.matches(e))) {
                ctrl.raw = result.entries;
                return;
            }
            const pictures = files.places.find((p) => p.icon === "pictures" && p.path !== "");
            ctrl.go(pictures ? pictures.path : files.home);
        }
    );
}

// Lists the controller's folder; `focusPath` puts the cursor back on the
// folder just left.
function load(ctrl, files, focusPath) {
    const target = ctrl.folder;
    ctrl.cursor = 0;
    ctrl.error = "";
    if (target === "shelf") {
        ctrl.raw = files.shelf;
        ctrl.loading = false;
        return;
    }
    ctrl.raw = [];
    ctrl.loading = true;
    const done = (ok, result) => {
        if (ctrl.folder !== target) return;
        ctrl.loading = false;
        ctrl.raw = ok ? result.entries : [];
        ctrl.error = ok ? "" : String(result);
        if (focusPath)
            ctrl.cursor = Math.max(
                0,
                ctrl.entries.findIndex((e) => e.path === focusPath)
            );
        ctrl.scrollRequested(ctrl.cursor);
    };
    if (target === "recent:")
        files.request(
            "recents",
            {
                limit: 200,
                sort: ctrl.newest,
            },
            done
        );
    else
        files.request(
            "list",
            {
                path: target,
                hidden: false,
                sort: ctrl.newest,
            },
            done
        );
}
