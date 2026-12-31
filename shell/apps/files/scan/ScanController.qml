// Scan state and logic: finds scanners, reads their caps, runs scan jobs, saves or discards the session.
import QtQuick
import qs.apps.files
import "scan-caps.js" as ScanCaps
import "scan-run.js" as ScanRun

// Non-visual: the scan view and its parts read this and call its functions.
// The core finds eSCL scanners on the network and drives them directly.
QtObject {
    id: controller

    // Where save() puts the files.
    property string folder

    property var scanners: []
    property bool searching: false
    property string url: ""
    property var caps: null
    property bool loadingCaps: false
    property int resolution: 300
    property string color: "color"
    property string format: "pdf"
    property string name: defaultName()

    // The session collecting pages (0 before the first page) and its pages
    // as {"page", "image"}.
    property int session: 0
    property var pages: []
    // The job in flight and whether it is a preview.
    property int job: 0
    property bool previewing: false
    property string previewImage: ""
    // The page shown large; -1 shows the preview.
    property int shownPage: -1
    property string error: ""
    property var saved: []
    property bool saving: false

    readonly property bool busy: job !== 0 || saving
    readonly property string glass: shownPage >= 0 && shownPage < pages.length ? pages[shownPage].image : previewImage
    readonly property var scanner: scanners.find(s => s.url === url) || null

    // Finished scan jobs land here.
    readonly property Connections jobWatch: Connections {
        target: Files

        function onScanJob(event) {
            ScanRun.finished(controller, event);
        }
    }

    function defaultName() {
        return "Scan " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH.mm"); // i18n: not text
    }

    function refresh() {
        searching = true;
        error = "";
        Files.request("scanners", {}, (ok, result) => {
            controller.searching = false;
            if (!ok) {
                controller.error = String(result);
                return;
            }
            controller.scanners = result.scanners;
            if (!result.scanners.some(s => s.url === controller.url))
                controller.choose(result.scanners.length > 0 ? result.scanners[0].url : "");
        });
    }

    function choose(address) {
        url = address;
        caps = null;
        if (address === "")
            return;
        loadingCaps = true;
        Files.request("scannerCaps", {
            "url": address
        }, (ok, result) => {
            if (controller.url !== address)
                return;
            controller.loadingCaps = false;
            if (!ok) {
                controller.error = String(result);
                return;
            }
            controller.applyCaps(result);
        });
    }

    // Takes a scanner's caps, keeping the resolution and color if it has them.
    function applyCaps(result) {
        ScanCaps.apply(controller, result);
    }

    function start(preview) {
        ScanRun.start(controller, Files, preview);
    }

    function save() {
        ScanRun.save(controller, Files);
    }

    function discard() {
        if (session !== 0)
            Files.request("scanDiscard", {
                "session": session
            });
        reset();
        saved = [];
    }

    // A fresh session; the preview stays on the glass.
    function reset() {
        session = 0;
        pages = [];
        shownPage = -1;
        name = defaultName();
    }

    Component.onCompleted: refresh()
    Component.onDestruction: {
        if (session !== 0)
            Files.request("scanDiscard", {
                "session": session
            });
    }
}
