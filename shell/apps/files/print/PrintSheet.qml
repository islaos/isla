// Print sheet: picks a CUPS printer and options over IPP and follows each job to the end.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// Print: a sheet over its host for `paths`. The core speaks IPP to the
// local CUPS: printers (the default first), what the chosen one supports,
// one job per file, then each job's state as it moves until it ends, with
// a Cancel while it can still be stopped.
Item {
    id: sheet

    property var paths: []
    readonly property bool open: active
    // Jobs wait in the queue as held (job-hold-until): for testing against
    // a real printer without printing anything.
    property bool hold: false

    property bool active: false
    property real progress: active ? 1 : 0
    property var files: []
    property var printers: []
    property bool loadingPrinters: false
    property string printer: ""
    property var options: null
    property bool loadingOptions: false
    property string error: ""
    property bool showAllPaper: false

    property int copies: 1
    property bool allPages: true
    property string pages: ""
    property string color: ""
    property string sides: "one-sided"
    property string media: ""
    property var quality: null

    // Started jobs: {"key", "job", "name", "state", "reasons", "error"}.
    property var jobs: []

    readonly property var printerEntry: printers.find(p => p.name === printer) || null
    readonly property bool pagesValid: allPages || validRanges(pages)
    readonly property bool canPrint: printer !== "" && options !== null && files.length > 0 && pagesValid
    readonly property int maxCopies: options && options.copies ? options.copies[1] : 99

    readonly property var paperNames: ({
            "iso_a4_210x297mm": "A4",
            "iso_a3_297x420mm": "A3",
            "iso_a5_148x210mm": "A5",
            "iso_a6_105x148mm": "A6",
            "iso_b5_176x250mm": "B5",
            "jis_b5_182x257mm": "JIS B5",
            "na_letter_8.5x11in": "Letter",
            "na_legal_8.5x14in": "Legal",
            "na_executive_7.25x10.5in": "Executive",
            "na_index-4x6_4x6in": "Photo 4x6 in",
            "na_5x7_5x7in": "Photo 5x7 in",
            "na_govt-letter_8x10in": "Photo 8x10 in",
            "om_small-photo_100x150mm": "Photo 10x15 cm",
            "iso_c5_162x229mm": "Envelope C5",
            "iso_dl_110x220mm": "Envelope DL",
            "na_number-10_4.125x9.5in": "Envelope #10",
            "oe_photo-l_3.5x5in": "Photo L"
        })

    signal closed

    function show(list) {
        paths = list || [];
        active = true;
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
                    sheet.files = sheet.files.map(f => f.path === result.path ? result : f);
            });
        refreshPrinters();
        forceActiveFocus();
    }

    function hide() {
        if (!active)
            return;
        active = false;
        closed();
    }

    function refreshPrinters() {
        loadingPrinters = true;
        Files.request("printers", {}, (ok, result) => {
            sheet.loadingPrinters = false;
            if (!ok) {
                sheet.error = String(result);
                return;
            }
            const list = result.printers.slice().sort((a, b) => (b.default ? 1 : 0) - (a.default ? 1 : 0));
            sheet.printers = list;
            if (!list.some(p => p.name === sheet.printer))
                sheet.choosePrinter(list.length > 0 ? list[0].name : "");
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
            if (sheet.printer !== name)
                return;
            sheet.loadingOptions = false;
            if (!ok) {
                sheet.error = String(result);
                return;
            }
            sheet.options = result;
            sheet.copies = Math.min(sheet.copies, result.copies ? result.copies[1] : 99);
            const colors = result.colors || [];
            sheet.color = colors.includes("color") ? "color" : (colors[0] || "");
            const sides = result.sides || [];
            sheet.sides = sides.includes("one-sided") ? "one-sided" : (sides[0] || "");
            sheet.media = result.mediaDefault || (result.media || [])[0] || "";
            const qualities = result.qualities || [];
            const normal = qualities.find(q => sheet.qualityName(q) === "Normal");
            sheet.quality = normal !== undefined ? normal : (qualities.length > 0 ? qualities[0] : null);
        });
    }

    // "1-3, 5": page numbers from 1, each range ascending.
    function validRanges(text) {
        const parts = text.split(",").map(p => p.trim());
        if (parts.length === 0 || parts.some(p => p === ""))
            return false;
        for (const part of parts) {
            const m = /^(\d+)(?:\s*-\s*(\d+))?$/.exec(part);
            if (!m)
                return false;
            const from = parseInt(m[1]);
            const to = m[2] === undefined ? from : parseInt(m[2]);
            if (from < 1 || to < from)
                return false;
        }
        return true;
    }

    // CUPS' description, else the queue name with its underscores as
    // spaces ("HP_DeskJet_2900" reads "HP DeskJet 2900").
    function printerName(printer) {
        return printer.info && printer.info !== printer.name ? printer.info : printer.name.replace(/_/g, " ");
    }

    function paperName(keyword) {
        if (paperNames[keyword])
            return paperNames[keyword];
        // "iso_b4_250x353mm" reads as "250 x 353 mm".
        const m = /_([\d.]+)x([\d.]+)(mm|in)$/.exec(keyword);
        return m ? m[1] + " x " + m[2] + " " + m[3] : keyword;
    }

    function colorName(keyword) {
        return ({
                "color": "Color",
                "monochrome": "Black and white",
                "auto": "Automatic",
                "bi-level": "Black and white (bi-level)",
                "process-monochrome": "Grayscale"
            })[keyword] || keyword;
    }

    function sidesName(keyword) {
        return ({
                "one-sided": "One-sided",
                "two-sided-long-edge": "Two-sided, long edge",
                "two-sided-short-edge": "Two-sided, short edge"
            })[keyword] || keyword;
    }

    // IPP print-quality is 3, 4, 5; the core may pass names or numbers.
    function qualityName(value) {
        return ({
                "3": "Draft",
                "4": "Normal",
                "5": "High",
                "draft": "Draft",
                "normal": "Normal",
                "high": "High"
            })[String(value)] || String(value);
    }

    function stateName(state) {
        return ({
                "pending": "Waiting",
                "held": "Held",
                "processing": "Printing",
                "stopped": "Stopped",
                "canceled": "Canceled",
                "aborted": "Failed",
                "completed": "Printed",
                "sending": "Sending"
            })[state] || state;
    }

    function printerStateName(state) {
        return ({
                "idle": "Ready",
                "processing": "Printing",
                "stopped": "Stopped"
            })[state] || state;
    }

    // "media-empty-warning" reads as "media empty".
    function reasonsText(reasons) {
        const list = Array.isArray(reasons) ? reasons : String(reasons || "").split(",");
        return list.map(r => String(r).trim()).filter(r => r !== "" && r !== "none" && !/^job-(printing|queued|completed-successfully|incoming|hold-until-specified|canceled-by-user)$/.test(r)).map(r => r.replace(/-(report|warning|error)$/, "").replace(/^job-/, "").replace(/-/g, " ")).join(", ");
    }

    function ended(state) {
        return state === "canceled" || state === "aborted" || state === "completed";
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
                "state": "sending",
                "reasons": [],
                "error": ""
            });
            Files.request("print", Object.assign({
                "path": file.path
            }, args), (ok, result) => {
                if (ok)
                    sheet.updateJob(key, {
                        "job": result.job,
                        "state": sheet.jobs.find(j => j.key === key).state === "sending" ? "pending" : sheet.jobs.find(j => j.key === key).state
                    });
                else
                    sheet.updateJob(key, {
                        "state": "aborted",
                        "error": String(result)
                    });
            });
        }
        jobs = jobs.concat(started);
        // The jobs list is the sheet's last section: bring it into view.
        Qt.callLater(() => flick.contentY = Math.max(0, flick.contentHeight - flick.height));
    }

    function cancelJob(job) {
        Files.request("cancelPrint", {
            "job": job
        }, (ok, result) => {
            if (!ok)
                sheet.error = String(result);
        });
    }

    // Only Esc: paper and ink are not spent on a stray Enter, Print takes
    // a click.
    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            hide();
            return true;
        }
        return false;
    }

    anchors.fill: parent
    z: 50
    visible: progress > 0.001

    Keys.onPressed: event => {
        event.accepted = sheet.handleKey(event);
    }

    Behavior on progress {
        NumberAnimation {
            duration: sheet.active ? 260 : 150
            easing.type: sheet.active ? Easing.OutCubic : Easing.InQuad
        }
    }

    Connections {
        target: Files

        function onPrintJob(job) {
            if (sheet.jobs.some(j => j.job === job.job))
                sheet.jobs = sheet.jobs.map(j => j.job === job.job ? Object.assign({}, j, {
                            "state": job.state,
                            "reasons": job.reasons || []
                        }) : j);
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.6 * sheet.progress

        MouseArea {
            anchors.fill: parent
            enabled: sheet.active
            onClicked: sheet.hide()
            onWheel: wheel => wheel.accepted = true
        }
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: Math.min(sheet.width - 32, 600)
        height: Math.min(sheet.height - 32, header.height + content.implicitHeight + footer.height + 12)
        radius: 22
        color: Qt.rgba(Theme.ink.r * 0.11, Theme.ink.g * 0.11, Theme.ink.b * 0.11, 1)
        opacity: sheet.progress
        scale: 0.96 + 0.04 * sheet.progress
        clip: true

        MouseArea {
            anchors.fill: parent
            onClicked: sheet.forceActiveFocus()
        }

        Item {
            id: header

            width: parent.width
            height: 64

            Rectangle {
                id: badge

                x: 20
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 36
                radius: 12
                color: Theme.fill

                Glyph {
                    anchors.centerIn: parent
                    text: FileIcons.printer
                    size: 19
                }
            }

            Column {
                anchors.left: badge.right
                anchors.leftMargin: 12
                anchors.right: closeButton.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    text: "Print"
                    font.family: Theme.font
                    font.pixelSize: 17
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }
                Text {
                    width: parent.width
                    elide: Text.ElideMiddle
                    text: sheet.files.length === 1 ? sheet.files[0].name : sheet.files.length + " files"
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }
            }

            CircleButton {
                id: closeButton

                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                diameter: 34
                glyph: FileIcons.close
                label: "Close"
                onClicked: sheet.hide()
            }
        }

        Flickable {
            id: flick

            y: header.height
            width: parent.width
            height: parent.height - header.height - footer.height
            contentHeight: content.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: content

                x: 20
                width: flick.width - 40
                spacing: 16

                Section {
                    title: "Printer"
                }

                Column {
                    width: parent.width
                    spacing: 4

                    Repeater {
                        model: sheet.printers

                        Rectangle {
                            id: printerRow

                            required property var modelData
                            readonly property bool chosen: modelData.name === sheet.printer

                            width: parent.width
                            height: 50
                            radius: 14
                            color: chosen ? Theme.fillHover : (rowMouse.containsMouse ? Theme.fill : "transparent")
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: sheet.printerName(modelData)
                            Accessible.checked: chosen

                            Rectangle {
                                id: radio

                                x: 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: 18
                                height: 18
                                radius: 9
                                color: "transparent"
                                border.width: printerRow.chosen ? 5 : 1.5
                                border.color: printerRow.chosen ? Theme.accent : Theme.inkFaint
                            }

                            Column {
                                anchors.left: radio.right
                                anchors.leftMargin: 12
                                anchors.right: stateChip.left
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: sheet.printerName(printerRow.modelData) + (printerRow.modelData.default ? "  (default)" : "")
                                    font.family: Theme.font
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                    color: Theme.ink
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    visible: text !== ""
                                    text: [printerRow.modelData.model, sheet.reasonsText(printerRow.modelData.reasons)].filter(t => t).join(", ")
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: Theme.inkDim
                                    renderType: Text.NativeRendering
                                }
                            }

                            Rectangle {
                                id: stateChip

                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: stateLabel.implicitWidth + 18
                                height: 22
                                radius: 11
                                color: printerRow.modelData.state === "stopped" || !printerRow.modelData.accepting ? Qt.alpha(Theme.danger, 0.2) : Theme.fill

                                Text {
                                    id: stateLabel

                                    anchors.centerIn: parent
                                    text: printerRow.modelData.accepting === false ? "Not accepting jobs" : sheet.printerStateName(printerRow.modelData.state)
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: printerRow.modelData.state === "stopped" || printerRow.modelData.accepting === false ? Theme.danger : Theme.inkDim
                                    renderType: Text.NativeRendering
                                }
                            }

                            MouseArea {
                                id: rowMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: sheet.choosePrinter(printerRow.modelData.name)
                            }
                        }
                    }

                    Row {
                        visible: sheet.loadingPrinters || sheet.printers.length === 0
                        height: 40
                        spacing: 10

                        PickSpinner {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: sheet.loadingPrinters
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: sheet.loadingPrinters ? "Looking for printers" : "No printers. Add one in the printer settings."
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.inkDim
                            renderType: Text.NativeRendering
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: 12
                    visible: sheet.options !== null
                    opacity: sheet.loadingOptions ? 0.5 : 1

                    Section {
                        title: "Options"
                    }

                    Option {
                        label: "Copies"

                        Row {
                            spacing: 10

                            CircleButton {
                                anchors.verticalCenter: parent.verticalCenter
                                diameter: 30
                                glyph: FileIcons.minus
                                label: "Fewer copies"
                                opacity: sheet.copies > 1 ? 1 : 0.4
                                onClicked: sheet.copies = Math.max(1, sheet.copies - 1)
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 28
                                horizontalAlignment: Text.AlignHCenter
                                text: sheet.copies
                                font.family: Theme.font
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                color: Theme.ink
                                renderType: Text.NativeRendering
                            }
                            CircleButton {
                                anchors.verticalCenter: parent.verticalCenter
                                diameter: 30
                                glyph: FileIcons.plus
                                label: "More copies"
                                opacity: sheet.copies < sheet.maxCopies ? 1 : 0.4
                                onClicked: sheet.copies = Math.min(sheet.maxCopies, sheet.copies + 1)
                            }
                        }
                    }

                    Option {
                        label: "Pages"

                        Row {
                            spacing: 10

                            PrintSegmented {
                                anchors.verticalCenter: parent.verticalCenter
                                enabled: sheet.options === null || sheet.options.pageRanges !== false
                                options: [
                                    {
                                        "value": true,
                                        "label": "All"
                                    },
                                    {
                                        "value": false,
                                        "label": "Range"
                                    }
                                ]
                                value: sheet.allPages
                                onPicked: value => {
                                    sheet.allPages = value;
                                    if (!value)
                                        rangeInput.forceActiveFocus();
                                }
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !sheet.allPages
                                width: 150
                                height: 30
                                radius: 15
                                color: Theme.fill
                                border.width: sheet.pagesValid || sheet.pages === "" ? (rangeInput.activeFocus ? 1 : 0) : 1.5
                                border.color: sheet.pagesValid || sheet.pages === "" ? Theme.inkFaint : Theme.danger

                                TextInput {
                                    id: rangeInput

                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    verticalAlignment: TextInput.AlignVCenter
                                    text: sheet.pages
                                    onTextEdited: sheet.pages = text
                                    onAccepted: sheet.forceActiveFocus()
                                    clip: true
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    color: Theme.ink
                                    selectionColor: Qt.alpha(Theme.accent, 0.45)
                                    selectedTextColor: Theme.ink
                                    renderType: Text.NativeRendering
                                    Keys.onEscapePressed: sheet.forceActiveFocus()

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: rangeInput.text === ""
                                        text: "e.g. 1-3, 5"
                                        font: rangeInput.font
                                        color: Theme.inkFaint
                                        renderType: Text.NativeRendering
                                    }
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !sheet.allPages && sheet.pages !== "" && !sheet.pagesValid
                                text: "Use page numbers like 1-3, 5"
                                font.family: Theme.font
                                font.pixelSize: 12
                                color: Theme.danger
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    Option {
                        label: "Color"
                        visible: sheet.options !== null && (sheet.options.colors || []).length > 0

                        PrintSegmented {
                            options: sheet.options ? (sheet.options.colors || []).map(c => ({
                                        "value": c,
                                        "label": sheet.colorName(c)
                                    })) : []
                            value: sheet.color
                            onPicked: value => sheet.color = value
                        }
                    }

                    Option {
                        label: "Sides"
                        visible: sheet.options !== null && (sheet.options.sides || []).length > 1

                        PrintSegmented {
                            options: sheet.options ? (sheet.options.sides || []).map(s => ({
                                        "value": s,
                                        "label": sheet.sidesName(s)
                                    })) : []
                            value: sheet.sides
                            onPicked: value => sheet.sides = value
                        }
                    }

                    Option {
                        id: paperOption

                        // The everyday sizes (and the chosen one) up
                        // front, every other size behind "More sizes".
                        readonly property var all: sheet.options ? (sheet.options.media || []) : []
                        readonly property var everyday: ["iso_a4_210x297mm", "na_letter_8.5x11in", "na_legal_8.5x14in", "iso_a5_148x210mm", "om_small-photo_100x150mm", "na_index-4x6_4x6in"]
                        readonly property var common: all.filter(m => everyday.includes(m) || m === sheet.media)

                        label: "Paper"
                        visible: all.length > 0

                        Flow {
                            width: content.width - 110
                            spacing: 4

                            Repeater {
                                model: sheet.showAllPaper || paperOption.common.length === 0 ? paperOption.all : paperOption.common

                                PickChip {
                                    required property string modelData

                                    text: sheet.paperName(modelData)
                                    on: modelData === sheet.media
                                    onClicked: sheet.media = modelData
                                }
                            }

                            PickChip {
                                visible: paperOption.common.length > 0 && paperOption.common.length < paperOption.all.length
                                outline: true
                                text: sheet.showAllPaper ? "Fewer" : "More sizes"
                                onClicked: sheet.showAllPaper = !sheet.showAllPaper
                            }
                        }
                    }

                    Option {
                        label: "Quality"
                        visible: sheet.options !== null && (sheet.options.qualities || []).length > 1

                        PrintSegmented {
                            options: sheet.options ? (sheet.options.qualities || []).map(q => ({
                                        "value": q,
                                        "label": sheet.qualityName(q)
                                    })) : []
                            value: sheet.quality
                            onPicked: value => sheet.quality = value
                        }
                    }
                }

                Section {
                    title: sheet.files.length === 1 ? "File" : sheet.files.length + " files"
                }

                Column {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: sheet.files

                        Item {
                            id: fileRow

                            required property var modelData

                            width: parent.width
                            height: 38

                            FileThumb {
                                id: fileThumb

                                anchors.verticalCenter: parent.verticalCenter
                                width: 34
                                height: 34
                                entry: fileRow.modelData
                            }

                            Text {
                                anchors.left: fileThumb.right
                                anchors.leftMargin: 12
                                anchors.right: fileSize.left
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideMiddle
                                text: fileRow.modelData.name
                                font.family: Theme.font
                                font.pixelSize: 14
                                color: Theme.ink
                                renderType: Text.NativeRendering
                            }

                            Text {
                                id: fileSize

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: fileRow.modelData.size > 0 ? Files.formatSize(fileRow.modelData.size) : ""
                                font.family: Theme.font
                                font.pixelSize: 12
                                color: Theme.inkDim
                                renderType: Text.NativeRendering
                            }
                        }
                    }
                }

                Section {
                    visible: sheet.jobs.length > 0
                    title: "Jobs"
                }

                Column {
                    width: parent.width
                    spacing: 6
                    visible: sheet.jobs.length > 0

                    Repeater {
                        model: sheet.jobs

                        Rectangle {
                            id: jobRow

                            required property var modelData
                            readonly property string state: modelData.state
                            readonly property bool failed: state === "aborted" || state === "stopped"
                            readonly property string reasons: modelData.error !== "" ? modelData.error : sheet.reasonsText(modelData.reasons)

                            width: parent.width
                            height: 52
                            radius: 14
                            color: Theme.fill

                            PickSpinner {
                                id: jobSpinner

                                x: 14
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !sheet.ended(jobRow.state) && jobRow.state !== "held"
                                size: 18
                            }

                            Glyph {
                                anchors.centerIn: jobSpinner
                                visible: !jobSpinner.visible
                                text: jobRow.state === "completed" ? FileIcons.check : (jobRow.state === "held" ? FileIcons.pause : FileIcons.close)
                                color: jobRow.failed ? Theme.danger : (jobRow.state === "completed" ? Theme.accent : Theme.inkDim)
                                size: 18
                            }

                            Column {
                                anchors.left: jobSpinner.right
                                anchors.leftMargin: 12
                                anchors.right: cancelButton.visible ? cancelButton.left : parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    width: parent.width
                                    elide: Text.ElideMiddle
                                    text: jobRow.modelData.name + (jobRow.modelData.job > 0 ? "  #" + jobRow.modelData.job : "")
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: Theme.ink
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: sheet.stateName(jobRow.state) + (jobRow.reasons !== "" ? ": " + jobRow.reasons : "")
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: jobRow.failed ? Theme.danger : Theme.inkDim
                                    renderType: Text.NativeRendering
                                }
                            }

                            PickButton {
                                id: cancelButton

                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                visible: jobRow.modelData.job > 0 && !sheet.ended(jobRow.state)
                                size: 30
                                text: "Cancel job"
                                onClicked: sheet.cancelJob(jobRow.modelData.job)
                            }
                        }
                    }
                }

                Item {
                    width: 1
                    height: 4
                }
            }
        }

        Item {
            id: footer

            anchors.bottom: parent.bottom
            width: parent.width
            height: 64

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 20
                anchors.right: buttons.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: sheet.error !== "" ? sheet.error : (sheet.hold ? "Jobs are held in the queue" : "")
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: 12
                color: sheet.error !== "" ? Theme.danger : Theme.inkFaint
                renderType: Text.NativeRendering
            }

            Row {
                id: buttons

                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                PickButton {
                    size: 38
                    text: "Close"
                    onClicked: sheet.hide()
                }

                PickButton {
                    size: 38
                    accent: true
                    glyph: FileIcons.printer
                    text: sheet.files.length > 1 ? "Print " + sheet.files.length : "Print"
                    enabled: sheet.canPrint
                    onClicked: sheet.submit()
                }
            }
        }
    }

    component Section: Text {
        property string title

        text: title
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Bold
        color: Theme.inkFaint
        renderType: Text.NativeRendering
    }

    // A labeled row: the label in a fixed column, the control after it.
    component Option: Item {
        id: option

        property string label
        default property alias control: holder.data

        width: parent ? parent.width : 0
        height: Math.max(30, holder.childrenRect.height)

        Text {
            width: 100
            height: 30
            verticalAlignment: Text.AlignVCenter
            text: option.label
            font.family: Theme.font
            font.pixelSize: 13
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }

        Item {
            id: holder

            x: 110
            width: parent.width - 110
            height: childrenRect.height
        }
    }
}
