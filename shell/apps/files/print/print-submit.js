// Print submit: one job per file, started through the core and tracked on the controller.

// One print job per file, added to the controller's `jobs`.
function submit(ctrl, files) {
    if (!ctrl.canPrint) return;
    ctrl.error = "";
    const args = {
        printer: ctrl.printer,
        copies: ctrl.copies,
        pages: ctrl.allPages ? "" : ctrl.pages.replace(/\s+/g, ""),
        color: ctrl.color,
        sides: ctrl.sides,
        media: ctrl.media,
        hold: ctrl.hold,
    };
    if (ctrl.quality !== null) args.quality = ctrl.quality;
    const started = [];
    for (const file of ctrl.files) {
        const key = file.path + "|" + Date.now() + "|" + started.length;
        started.push({
            key: key,
            job: 0,
            name: file.name,
            path: file.path,
            state: "sending", // i18n: not text
            reasons: [],
            error: "",
        });
        files.request(
            "print",
            Object.assign(
                {
                    path: file.path,
                },
                args
            ),
            (ok, result) => {
                if (ok)
                    ctrl.updateJob(key, {
                        job: result.job,
                        state:
                            ctrl.jobs.find((j) => j.key === key).state === "sending"
                                ? "pending" // i18n: not text
                                : ctrl.jobs.find((j) => j.key === key).state,
                    });
                else
                    ctrl.updateJob(key, {
                        state: "aborted", // i18n: not text
                        error: String(result),
                    });
            }
        );
    }
    ctrl.jobs = ctrl.jobs.concat(started);
    ctrl.submitted();
}
