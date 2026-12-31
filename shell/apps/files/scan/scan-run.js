// Scan run: starting a scan or preview, taking a finished job and saving the session.

// A scan job's event from the core: failed, or a page or the preview done.
function finished(ctrl, event) {
    if (event.job !== ctrl.job) return;
    if (event.state === "scanning") return;
    ctrl.job = 0;
    if (event.state === "failed") {
        ctrl.error = event.error || qsTrId("files.scanRun.theScanFailed");
        return;
    }
    if (ctrl.previewing) {
        ctrl.previewImage = event.image;
        ctrl.shownPage = -1;
    } else {
        ctrl.pages = ctrl.pages.concat([
            {
                page: event.page,
                image: event.image,
            },
        ]);
        ctrl.shownPage = ctrl.pages.length - 1;
    }
}

function start(ctrl, files, preview) {
    if (ctrl.busy || ctrl.url === "") return;
    ctrl.error = "";
    ctrl.saved = [];
    ctrl.previewing = preview;
    ctrl.job = -1;
    files.request(
        "scan",
        {
            url: ctrl.url,
            preview: preview,
            resolution: preview ? 75 : ctrl.resolution,
            color: preview ? "color" : ctrl.color,
            session: preview ? 0 : ctrl.session,
        },
        (ok, result) => {
            if (!ok) {
                ctrl.job = 0;
                ctrl.error = String(result);
                return;
            }
            ctrl.job = result.job;
            if (!preview) ctrl.session = result.session;
        }
    );
}

function save(ctrl, files) {
    if (ctrl.busy || ctrl.pages.length === 0) return;
    ctrl.saving = true;
    ctrl.error = "";
    files.request(
        "scanFinish",
        {
            session: ctrl.session,
            dir: ctrl.folder,
            name: ctrl.name.trim() || ctrl.defaultName(),
            format: ctrl.format,
        },
        (ok, result) => {
            ctrl.saving = false;
            if (!ok) {
                ctrl.error = String(result);
                return;
            }
            ctrl.saved = result.paths;
            ctrl.reset();
        }
    );
}
