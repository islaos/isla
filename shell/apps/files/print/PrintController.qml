// Print state and work: the files, CUPS printers and options, the chosen settings and the started jobs.
import QtQuick
import qs.apps.files
import "print-names.js" as PrintNames

// The core speaks IPP to the local CUPS: printers (the default first),
// what the chosen one supports, one job per file, then each job's state as
// it moves until it ends.
QtObject {
    id: controller

    // Jobs wait in the queue as held (job-hold-until): for testing against
    // a real printer without printing anything.
    property bool hold: false

    property var files: []
    property var printers: []
    property bool loadingPrinters: false
    property string printer: ""
    property var options: null
    property bool loadingOptions: false
    property string error: ""

    property int copies: 1
    property bool allPages: true
    property string pages: ""
    property string color: ""
    property string sides: "one-sided"
    property string media: ""
    property var quality: null

    // Started jobs: {"key", "job", "name", "path", "state", "reasons", "error"}.
    property var jobs: []

    readonly property bool pagesValid: allPages || PrintNames.validRanges(pages)
    readonly property bool canPrint: printer !== "" && options !== null && files.length > 0 && pagesValid
    readonly property int maxCopies: options && options.copies ? options.copies[1] : 99

    // Each job's state as the core reports it, for the jobs started here.
    readonly property Connections jobWatch: Connections {
        target: Files

        function onPrintJob(job) {
            if (controller.jobs.some(j => j.job === job.job))
                controller.jobs = controller.jobs.map(j => j.job === job.job ? Object.assign({}, j, {
                            "state": job.state,
                            "reasons": job.reasons || []
                        }) : j);
        }
    }

    // Jobs were added to `jobs` by a submit.
    signal submitted

    // A fresh start for `paths`: their details, then the printers.
    function load(paths) {
        error = "";
        jobs = [];
        files = paths.map(p => ({
                    "name": Files.baseName(p),
                    "path": p,
                    "dir": false,
                    "kind": "other",
                    "size": 0,
                    "mtime": 0
                }));
        for (const path of paths)
            Files.request("stat", {
                "path": path
            }, (ok, result) => {
                if (ok)
                    controller.files = controller.files.map(f => f.path === result.path ? result : f);
            });
        refreshPrinters();
    }

    function refreshPrinters() {
        loadingPrinters = true;
        Files.request("printers", {}, (ok, result) => {
            controller.loadingPrinters = false;
            if (!ok) {
                controller.error = String(result);
                return;
            }
            const list = result.printers.slice().sort((a, b) => (b.default ? 1 : 0) - (a.default ? 1 : 0));
            controller.printers = list;
            if (!list.some(p => p.name === controller.printer))
                controller.choosePrinter(list.length > 0 ? list[0].name : "");
        });
    }

    function choosePrinter(name) {
        printer = name;
        options = null;
        if (name === "")
            return;
        loadingOptions = true;
        Files.request("printerOptions", {
            "printer": name
        }, (ok, result) => {
            if (controller.printer !== name)
                return;
            controller.loadingOptions = false;
            if (!ok) {
                controller.error = String(result);
                return;
            }
            controller.applyOptions(result);
        });
    }

    // The printer's options and, within them, the usual defaults.
    function applyOptions(result) {
        options = result;
        copies = Math.min(copies, result.copies ? result.copies[1] : 99);
        const colors = result.colors || [];
        color = colors.includes("color") ? "color" : (colors[0] || "");
        const sideList = result.sides || [];
        sides = sideList.includes("one-sided") ? "one-sided" : (sideList[0] || "");
        media = result.mediaDefault || (result.media || [])[0] || "";
        const qualities = result.qualities || [];
        const normal = qualities.find(q => PrintNames.qualityName(q) === "Normal");
        quality = normal !== undefined ? normal : (qualities.length > 0 ? qualities[0] : null);
    }

    function updateJob(key, change) {
        jobs = jobs.map(j => j.key === key ? Object.assign({}, j, change) : j);
    }

    // One print job per file; `print` itself is a reserved name in QML.
    function submit() {
        if (!canPrint)
            return;
        error = "";
        const args = {
            "printer": printer,
            "copies": copies,
            "pages": allPages ? "" : pages.replace(/\s+/g, ""),
            "color": color,
            "sides": sides,
            "media": media,
            "hold": hold
        };
        if (quality !== null)
            args.quality = quality;
        const started = [];
        for (const file of files) {
            const key = file.path + "|" + Date.now() + "|" + started.length;
            started.push({
                "key": key,
                "job": 0,
                "name": file.name,
                "path": file.path,
                "state": "sending",
                "reasons": [],
                "error": ""
            });
            Files.request("print", Object.assign({
                "path": file.path
            }, args), (ok, result) => {
                if (ok)
                    controller.updateJob(key, {
                        "job": result.job,
                        "state": controller.jobs.find(j => j.key === key).state === "sending" ? "pending" : controller.jobs.find(j => j.key === key).state
                    });
                else
                    controller.updateJob(key, {
                        "state": "aborted",
                        "error": String(result)
                    });
            });
        }
        jobs = jobs.concat(started);
        submitted();
    }

    function cancelJob(job) {
        Files.request("cancelPrint", {
            "job": job
        }, (ok, result) => {
            if (!ok)
                controller.error = String(result);
        });
    }
}
