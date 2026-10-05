// Isla Files, the Desk: the file manager activity that composes the browser, sheets, search, scan and shelf.
import QtQuick
import Quickshell
import qs.apps.files.browser
import qs.apps.files.jobs
import qs.apps.files.print
import qs.apps.files.quicklook
import qs.apps.files.scan
import qs.apps.files.search
import qs.apps.files.sheets
import qs.apps.files.shelf
import qs.apps.files.widgets
import qs.pill
import qs.services.state
import qs.ui

// Isla Files: the Desk (mock concept 5), opened from IPC (toggleFiles,
// Super+E). The pill grows into a 1040x680 window on a 1440p monitor,
// scaled with the monitor's logical height (never below 0.85): places on
// the left, a toolbar with history, path bar, view and sort over the list
// or grid, jobs and a status line at the bottom. Typing anywhere searches
// (SearchPanel), Ctrl+Shift+S shows the shelf (ShelfPanel), Space opens
// Quick Look, Ctrl+P prints.
//
// Everything that touches files goes through the core (Files.request); this
// view keeps only what is on screen: the folder (FolderModel), history,
// selection by path (so it survives reloads), and which overlay is up.
Activity {
    id: view

    required property ShellScreen output

    readonly property int baseWidth: 1040
    readonly property int baseHeight: 680
    // Writable so the dev harness can try other monitor sizes.
    property real factor: Math.max(0.85, output.height / 1440)
    readonly property int sidebarWidth: Math.round(200 * Math.min(1, factor))
    readonly property int shelfWidth: Math.round(300 * Math.min(1, factor))

    readonly property alias folder: folderModel
    readonly property alias dragProxy: proxy
    readonly property bool contentFocused: content.activeFocus

    // History of visited paths, newest last.
    property var back: []
    property var forward: []
    // The folder this view showed last, reopened on the next open.
    property string lastPath: ""

    // Selection by path, so a reload keeps it; `current` is the keyboard
    // cursor (an index into folder.entries) and `anchor` where a Shift
    // range starts.
    property var selection: ({})
    property int selectedCount: 0
    property int current: -1
    property int anchor: -1
    property string currentPath: ""
    // Paths to select (and maybe rename) when the next listing arrives,
    // after a new folder, a rename, a paste or "show in folder".
    property var pendingPaths: []
    property bool pendingRename: false
    property string renaming: ""

    property bool searching: false
    property bool scanning: false
    property bool shelfOpen: false

    property var dragPaths: []
    property bool dragging: false
    property bool dragFromShelf: false
    property bool dragCopy: false

    // Work to do when a job ends, by job id.
    property var followups: ({})
    // The Open with submenu's apps for the file the menu is about.
    property var menuApps: null
    property real savedScroll: 0
    // The folder changed while a name was being edited: reload after.
    property bool staleWhileRenaming: false

    // Picking: Files.pick on this monitor turns the Desk into a file
    // chooser, with a bar at the bottom (title, the name to save as, the
    // filter, the answer) and the destructive actions off.
    readonly property var pickSpec: Files.pick !== null && Files.pick.screen === output.name ? Files.pick : null
    readonly property bool picking: pickSpec !== null
    readonly property bool pickSave: picking && pickSpec.mode === "save"
    // Folders are the answer: directory opens and saveFiles.
    readonly property bool pickFolders: picking && (pickSpec.directory || pickSpec.mode === "saveFiles")
    readonly property bool pickMany: picking && pickSpec.multiple
    // The filter chosen in the bar (an index into pickSpec.filters, -1 for
    // all files) and what is wrong with the typed name, if anything.
    property int pickFilter: -1
    property string pickError: ""
    // The pick the view set itself up for, the browsing to return to after
    // it, and the file whose name the save field took last.
    property var pickStarted: null
    property var pickSaved: null
    property string pickNamedPath: ""
    readonly property bool pickReady: {
        if (!picking)
            return false;
        if (pickSave)
            return nameInput.text.trim() !== "" && canWrite();
        if (folderModel.isTrash)
            return false;
        if (pickFolders)
            return folderModel.path.startsWith("/") || selectedEntries().some(e => e.dir);
        return selectedCount > 0;
    }

    name: "files"
    priority: 95
    keyboard: true
    radius: 28
    wanted: IslaState.filesScreen === output.name
    implicitWidth: Math.round(baseWidth * factor)
    implicitHeight: Math.round(baseHeight * factor)
    onDismissRequested: IslaState.closeFiles()

    onShownChanged: {
        if (!shown)
            return;
        Files.start();
        if (takeRequests())
            return;
        if (folderModel.path === "")
            navigate(lastPath || Files.home);
        else
            refresh();
        refocus();
    }

    onPickSpecChanged: {
        if (pickSpec === null)
            leavePick();
        else
            takeRequests();
    }

    // Files another filter hides leave the selection (after the listing
    // has been filtered again).
    onPickFilterChanged: Qt.callLater(view.dropHiddenSelection)

    function dropHiddenSelection() {
        const kept = {};
        for (const e of folderModel.entries)
            if (selection[e.path])
                kept[e.path] = true;
        setSelection(kept);
        setCurrent(folderModel.entries.findIndex(e => e.path === currentPath));
    }

    // A file chosen in a save lends its name to the field.
    onSelectionChanged: {
        if (!pickSave)
            return;
        const chosen = selectedEntries();
        if (chosen.length === 1 && !chosen[0].dir && chosen[0].path !== pickNamedPath) {
            pickNamedPath = chosen[0].path;
            setPickName(chosen[0].name, false);
        }
    }

    // Picks and `show` requests

    // Starts a pick or applies a `show` (Files.showing) meant for this
    // monitor once the view is up; true when one of them chose the folder.
    function takeRequests() {
        if (!shown)
            return false;
        if (picking && pickStarted !== pickSpec) {
            beginPick();
            return true;
        }
        const request = Files.showing;
        if (request && request.screen === output.name) {
            Files.showing = null;
            applyShow(request);
            return true;
        }
        return false;
    }

    // "folders" opens the first path; "items" opens the folder of the
    // first with those in it selected; "properties" adds its sheet.
    function applyShow(request) {
        searching = false;
        scanning = false;
        if (request.how === "folders") {
            navigate(request.paths[0]);
        } else {
            const dir = Files.parentOf(request.paths[0]);
            pendingPaths = request.paths.filter(p => Files.parentOf(p) === dir);
            navigate(dir);
            if (request.how === "properties")
                Files.request("stat", {
                    "path": request.paths[0]
                }, (ok, result) => {
                    if (ok)
                        view.showProperties(result);
                });
        }
        refocus();
    }

    function beginPick() {
        const spec = pickSpec;
        if (pickStarted === null)
            pickSaved = {
                "path": folderModel.path,
                "back": back,
                "forward": forward
            };
        pickStarted = spec;
        pickFilter = spec.filter;
        pickError = "";
        pickNamedPath = "";
        shelfOpen = false;
        menu.close();
        quickLook.hide();
        navigate(spec.folder);
        back = [];
        forward = [];
        if (pickSave)
            setPickName(spec.name, true);
        refocus();
    }

    // The pick is over (answered, cancelled or dropped): back to where
    // browsing was.
    function leavePick() {
        if (pickStarted === null)
            return;
        pickStarted = null;
        pickError = "";
        confirm.open = false;
        const saved = pickSaved;
        pickSaved = null;
        enter(saved && saved.path !== "" ? saved.path : Files.home);
        back = saved ? saved.back : [];
        forward = saved ? saved.forward : [];
    }

    function pickTitle() {
        if (!picking)
            return "";
        if (pickSpec.title)
            return pickSpec.title;
        if (pickSave)
            return "Save File";
        if (pickSpec.mode === "saveFiles")
            return "Save Files";
        if (pickSpec.directory)
            return pickMany ? "Choose Folders" : "Choose Folder";
        return pickMany ? "Open Files" : "Open File";
    }

    // The app's label without GTK mnemonics ("_Open"), else the mode's.
    function pickAcceptLabel() {
        if (!picking)
            return "";
        const label = pickSpec.acceptLabel.replace(/__/g, "\u0001").replace(/_/g, "").replace(/\u0001/g, "_");
        if (label !== "")
            return label;
        if (pickSave)
            return "Save";
        if (pickSpec.mode === "saveFiles")
            return "Save Here";
        return pickSpec.directory ? "Select" : "Open";
    }

    function pickFilterName() {
        if (!picking || pickFilter < 0)
            return "All files";
        return pickSpec.filters[pickFilter].name || "Filter " + (pickFilter + 1);
    }

    // A shell glob ("*.png", "IMG_????.[jJ]pg") as a case-insensitive
    // regular expression for whole names.
    function globRegex(glob) {
        let source = "";
        for (let i = 0; i < glob.length; i++) {
            const c = glob[i];
            const close = c === "[" ? glob.indexOf("]", i + 2) : -1;
            if (c === "*") {
                source += ".*";
            } else if (c === "?") {
                source += ".";
            } else if (close > 0) {
                const set = glob.slice(i + 1, close).replace(/\\/g, "\\\\");
                source += "[" + (set.startsWith("!") ? "^" + set.slice(1) : set) + "]";
                i = close;
            } else {
                source += c.replace(/[.+^${}()|[\]\\]/g, "\\$&");
            }
        }
        return new RegExp("^" + source + "$", "i");
    }

    // What a pick lists: folders always; files only when picking files and
    // they match the chosen filter's globs or MIME types (type/* too).
    // Null shows everything.
    function pickFilterFor(index, foldersOnly) {
        if (foldersOnly)
            return e => e.dir;
        const filter = index >= 0 && pickSpec ? pickSpec.filters[index] : null;
        if (!filter)
            return null;
        const globs = (filter.globs || []).map(globRegex);
        const mimes = (filter.mimes || []).map(m => String(m).toLowerCase());
        if (globs.length === 0 && mimes.length === 0)
            return null;
        const mimeMatches = mime => mimes.some(m => m === "*/*" || m === mime || (m.endsWith("/*") && mime.startsWith(m.slice(0, -1))));
        return e => e.dir || globs.some(r => r.test(e.name)) || mimeMatches((e.mime || "").toLowerCase());
    }

    // The filter list, right-aligned over the chip at (x, y) in the view
    // (MenuPanel: 236 wide, a 24 high header, 32 high rows, 12 padding).
    function openPickFilterMenu(x, y) {
        const items = [
            {
                "header": "Show"
            }
        ];
        pickSpec.filters.forEach((filter, i) => items.push({
                "text": filter.name || "Filter " + (i + 1),
                "checked": pickFilter === i,
                "action": () => view.pickFilter = i
            }));
        if (pickSpec.filter < 0)
            items.push({
                "text": "All files",
                "checked": pickFilter < 0,
                "action": () => view.pickFilter = -1
            });
        menu.popup(x - 236, y - 24 - 32 * (items.length - 1) - 12 - 6, items);
    }

    // The save name, the part before the extension selected.
    function setPickName(name, focus) {
        nameInput.text = name;
        const dot = name.lastIndexOf(".");
        nameInput.select(0, dot > 0 ? dot : name.length);
        if (focus)
            nameInput.forceActiveFocus();
    }

    // A key typed on the listing during a save goes to the name.
    function typeName(text) {
        nameInput.forceActiveFocus();
        if (nameInput.selectedText !== "")
            nameInput.remove(nameInput.selectionStart, nameInput.selectionEnd);
        nameInput.insert(nameInput.cursorPosition, text);
    }

    // The bar's main button (Enter in the name field too).
    function pickAccept() {
        if (!picking)
            return;
        if (pickSave) {
            pickSaveAs(nameInput.text);
            return;
        }
        const chosen = selectedEntries();
        if (pickFolders) {
            if (folderModel.isTrash)
                return;
            const dirs = chosen.filter(e => e.dir).map(e => e.path);
            if (dirs.length)
                finishPick(pickMany ? dirs : dirs.slice(0, 1));
            else if (folderModel.path.startsWith("/"))
                finishPick([folderModel.path]);
            return;
        }
        pickOpen(chosen);
    }

    // Opening during a pick: files are the answer (a save takes the
    // name), a folder is entered, nothing chosen accepts what the bar
    // would.
    function pickOpen(entries) {
        if (folderModel.isTrash) {
            toast("Restore it from the Trash first");
            return;
        }
        const files = pickFolders ? [] : entries.filter(e => e && !e.dir);
        const dir = entries.find(e => e && e.dir);
        if (files.length && pickSave) {
            setPickName(files[0].name, false);
            pickSaveAs(files[0].name);
        } else if (files.length) {
            finishPick((pickMany ? files : files.slice(0, 1)).map(e => e.path));
        } else if (dir) {
            navigate(dir.path);
            // A save goes back to its name in the new folder.
            if (pickSave)
                refocus();
        } else if (entries.length === 0 && (pickSave || pickFolders)) {
            pickAccept();
        }
    }

    // Saves as `text` in this folder: a bad name is refused in the bar,
    // a folder's name enters it, an existing file asks first.
    function pickSaveAs(text) {
        const spec = pickSpec;
        const name = text.trim();
        if (name === "")
            pickError = "Type a name";
        else if (name.indexOf("/") >= 0)
            pickError = "A name cannot contain \u201c/\u201d";
        else if (name === "." || name === "..")
            pickError = "Not a valid name";
        else if (!canWrite())
            pickError = "Choose a folder to save in";
        if (pickError !== "") {
            nameInput.forceActiveFocus();
            return;
        }
        const dir = folderModel.path;
        const target = (dir === "/" ? "" : dir) + "/" + name;
        Files.request("stat", {
            "path": target
        }, (ok, result) => {
            if (view.pickSpec !== spec)
                return;
            if (!ok) {
                view.finishPick([target]);
            } else if (result.dir) {
                view.navigate(target);
                view.setPickName(spec.name, true);
            } else {
                confirm.ask("Replace \u201c" + name + "\u201d?", "A file with this name already exists in \u201c" + Files.baseName(dir) + "\u201d. Replacing it overwrites what it holds.", "Replace", () => view.finishPick([target]));
            }
        });
    }

    function finishPick(paths) {
        Files.answerPick(paths, pickFilter, folderModel.path);
    }

    function cancelPick() {
        Files.answerPick(null, pickFilter);
    }

    // Keys during a pick, before the Desk's: true or false when decided
    // here, undefined to let handleKey go on. Edits that move, delete or
    // print are off; typing during a save goes to the name.
    function handlePickKey(event) {
        if (renaming !== "" || searching)
            return undefined;
        const key = event.key;
        if (event.modifiers & Qt.ControlModifier) {
            switch (key) {
            case Qt.Key_A:
                if (pickSave) {
                    nameInput.forceActiveFocus();
                    nameInput.selectAll();
                    return true;
                }
                return pickMany ? undefined : true;
            case Qt.Key_N:
                return pickSave || pickFolders ? undefined : true;
            case Qt.Key_C:
            case Qt.Key_L:
            case Qt.Key_F:
            case Qt.Key_H:
            case Qt.Key_R:
            case Qt.Key_1:
            case Qt.Key_2:
                return undefined;
            default:
                return true;
            }
        }
        if (event.modifiers & Qt.AltModifier)
            return undefined;
        if (key === Qt.Key_Delete || key === Qt.Key_F2)
            return true;
        if (pickSave && event.text.length === 1 && event.text.charCodeAt(0) > 32 && !(event.modifiers & Qt.MetaModifier)) {
            typeName(event.text);
            return true;
        }
        return undefined;
    }

    // Keys in the save name field: Enter saves, Esc gives the pick up,
    // and the listing still moves from there.
    function handleNameKey(event) {
        const key = event.key;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            pickAccept();
            return true;
        }
        if (key === Qt.Key_Escape) {
            IslaState.closeFiles();
            return true;
        }
        if (key === Qt.Key_Up || key === Qt.Key_Down || key === Qt.Key_PageUp || key === Qt.Key_PageDown || (event.modifiers & Qt.AltModifier) || (ctrl && [Qt.Key_L, Qt.Key_H, Qt.Key_R, Qt.Key_F, Qt.Key_1, Qt.Key_2].indexOf(key) >= 0))
            return handleKey(event);
        return false;
    }

    // Navigation

    function navigate(path) {
        if (!path)
            return;
        searching = false;
        scanning = false;
        renaming = "";
        if (path === folderModel.path) {
            refresh();
            return;
        }
        if (folderModel.path !== "") {
            back = back.concat([folderModel.path]).slice(-50);
            forward = [];
        }
        enter(path);
    }

    // Shows `path` without touching history.
    function enter(path) {
        selection = {};
        selectedCount = 0;
        current = -1;
        anchor = -1;
        currentPath = "";
        savedScroll = 0;
        folderModel.load(path);
        if (path.startsWith("/")) {
            lastPath = path;
            Files.request("watch", {
                "paths": [path]
            });
        }
    }

    function goBack() {
        if (back.length === 0)
            return;
        const path = back[back.length - 1];
        back = back.slice(0, -1);
        forward = forward.concat([folderModel.path]);
        searching = false;
        scanning = false;
        enter(path);
    }

    function goForward() {
        if (forward.length === 0)
            return;
        const path = forward[forward.length - 1];
        forward = forward.slice(0, -1);
        back = back.concat([folderModel.path]);
        searching = false;
        scanning = false;
        enter(path);
    }

    function goUp() {
        const path = folderModel.path;
        if (!path.startsWith("/") || path === "/")
            return;
        pendingPaths = [path];
        navigate(Files.parentOf(path));
    }

    function refresh() {
        savedScroll = activeView() ? activeView().contentY : 0;
        folderModel.reload();
    }

    function activeView() {
        return IslaState.filesView === "grid" ? gridView.view : list.view;
    }

    // A listing arrived: keep (or apply pending) selection and scroll.
    function folderLoaded(reload) {
        const entries = folderModel.entries;
        const index = {};
        entries.forEach((e, i) => index[e.path] = i);
        if (pendingPaths.length) {
            const next = {};
            let first = -1;
            for (const p of pendingPaths)
                if (index[p] !== undefined) {
                    next[p] = true;
                    if (first < 0 || index[p] < first)
                        first = index[p];
                }
            if (first >= 0) {
                setSelection(next);
                current = first;
                anchor = first;
                currentPath = entries[first].path;
                if (pendingRename && pendingPaths.length === 1)
                    renaming = pendingPaths[0];
                pendingPaths = [];
                pendingRename = false;
                return;
            }
            // Not there yet (the watcher may beat the reply): keep waiting
            // for the next listing.
        }
        if (reload) {
            const next = {};
            for (const p in selection)
                if (index[p] !== undefined)
                    next[p] = true;
            setSelection(next);
            current = currentPath !== "" && index[currentPath] !== undefined ? index[currentPath] : Math.min(current, entries.length - 1);
            const target = savedScroll;
            Qt.callLater(() => {
                const v = view.activeView();
                if (v)
                    v.contentY = Math.min(target, Math.max(0, v.contentHeight - v.height));
            });
        }
    }

    // Selection

    function setSelection(map) {
        // A pick of one thing keeps the newest of a wider selection.
        if (picking && !pickMany) {
            const keys = Object.keys(map);
            if (keys.length > 1) {
                map = {};
                map[keys[keys.length - 1]] = true;
            }
        }
        selection = map;
        selectedCount = Object.keys(map).length;
    }

    function isSelected(i) {
        const e = folderModel.entries[i];
        return e !== undefined && selection[e.path] === true;
    }

    function setCurrent(i) {
        current = i;
        currentPath = i >= 0 && i < folderModel.entries.length ? folderModel.entries[i].path : "";
    }

    function selectOnly(i) {
        const e = folderModel.entries[i];
        if (!e)
            return;
        const next = {};
        next[e.path] = true;
        setSelection(next);
        setCurrent(i);
        anchor = i;
    }

    function toggleSelect(i) {
        const e = folderModel.entries[i];
        if (!e)
            return;
        const next = Object.assign({}, selection);
        if (next[e.path])
            delete next[e.path];
        else
            next[e.path] = true;
        setSelection(next);
        setCurrent(i);
        anchor = i;
    }

    function selectRange(i) {
        const from = anchor >= 0 ? anchor : (current >= 0 ? current : i);
        const next = {};
        const entries = folderModel.entries;
        for (let k = Math.min(from, i); k <= Math.max(from, i); k++)
            next[entries[k].path] = true;
        setSelection(next);
        setCurrent(i);
        anchor = from;
    }

    function selectAll() {
        if (picking && !pickMany)
            return;
        const next = {};
        for (const e of folderModel.entries)
            next[e.path] = true;
        setSelection(next);
    }

    function clearSelection() {
        setSelection({});
    }

    function selectedEntries() {
        return folderModel.entries.filter(e => selection[e.path] === true);
    }

    function selectedPaths() {
        return selectedEntries().map(e => e.path);
    }

    function isCut(path) {
        return Files.clip.cut && Files.clip.paths.indexOf(path) >= 0;
    }

    // Opening

    function openIndex(i) {
        if (picking) {
            const entry = folderModel.entries[i];
            if (entry)
                pickOpen(pickMany && !entry.dir && isSelected(i) ? selectedEntries() : [entry]);
            return;
        }
        const e = folderModel.entries[i];
        if (!e)
            return;
        if (e.dir && !folderModel.isTrash)
            navigate(e.path);
        else if (folderModel.isTrash)
            showProperties(e);
        else if (isArchive(e))
            extract([e.path], "smart");
        else
            openPaths([e.path]);
    }

    function openSelection() {
        if (picking) {
            const chosen = selectedEntries();
            if (chosen.length === 0 && current >= 0 && folderModel.entries[current])
                chosen.push(folderModel.entries[current]);
            pickOpen(chosen);
            return;
        }
        const entries = selectedEntries();
        if (entries.length === 0 && current >= 0)
            entries.push(folderModel.entries[current]);
        if (entries.length === 0)
            return;
        if (folderModel.isTrash) {
            showProperties(entries[0]);
            return;
        }
        const dirs = entries.filter(e => e.dir);
        const files = entries.filter(e => !e.dir && !view.isArchive(e));
        const archives = entries.filter(e => !e.dir && view.isArchive(e));
        if (archives.length)
            extract(archives.map(e => e.path), "smart");
        if (files.length)
            openPaths(files.map(e => e.path));
        else if (dirs.length && !archives.length)
            navigate(dirs[0].path);
    }

    // Archives Enter and double-click unpack instead of handing them to
    // another app (Open with still does that).
    function isArchive(e) {
        return !e.dir && /\.(zip|7z|rar|tar|tgz|tbz2?|txz|tzst|gz|bz2|xz|zst)$/i.test(e.name);
    }

    function openPaths(paths, app) {
        // Search results during a pick: files are the answer when picking
        // files, else they show in their folder.
        if (picking) {
            if (pickSave || pickFolders || app)
                showInFolder(paths[0]);
            else
                finishPick(pickMany ? paths : paths.slice(0, 1));
            return;
        }
        const args = {
            "paths": paths
        };
        if (app)
            args.app = app;
        Files.request("open", args, (ok, result) => {
            if (!ok)
                view.toast("Could not open: " + result);
        });
    }

    function showInFolder(path) {
        pendingPaths = [path];
        navigate(Files.parentOf(path));
    }

    // Operations

    function follow(cmd, args, then) {
        Files.request(cmd, args, (ok, result) => {
            if (!ok) {
                view.toast(String(result));
                return;
            }
            if (!then || result.job === undefined)
                return;
            // A quick job can end before its reply arrives; Files keeps
            // finished jobs for a moment, so look there first.
            const known = Files.jobs[result.job];
            if (known && (known.state === "done" || known.state === "failed" || known.state === "cancelled")) {
                then(known);
                return;
            }
            const next = Object.assign({}, view.followups);
            next[result.job] = then;
            view.followups = next;
        });
    }

    // Copies or moves `paths` into `dir`; when `dir` is on screen the
    // results get selected once they show up.
    function transfer(paths, dir, copy, then) {
        const sources = paths.filter(p => p !== dir && (copy || Files.parentOf(p) !== dir));
        if (sources.length === 0 || !dir.startsWith("/"))
            return;
        follow(copy ? "copy" : "move", {
            "sources": sources,
            "dest": dir
        }, job => {
            if (job.state === "done" && dir === folderModel.path && job.results && job.results.length) {
                view.pendingPaths = job.results;
                view.refresh();
            }
            if (then)
                then(job);
        });
    }

    function trashPaths(paths) {
        if (picking)
            return;
        if (paths.length === 0)
            return;
        if (folderModel.isTrash) {
            deleteForever(paths);
            return;
        }
        follow("trash", {
            "paths": paths
        });
    }

    function deleteForever(paths) {
        if (picking)
            return;
        if (paths.length === 0)
            return;
        const what = paths.length === 1 ? "\u201c" + Files.baseName(paths[0]) + "\u201d" : paths.length + " items";
        confirm.ask("Delete " + what + " forever?", "This cannot be undone.", "Delete", () => view.follow("delete", {
                "paths": paths
            }));
    }

    function emptyTrash() {
        if (picking)
            return;
        confirm.ask("Empty the Trash?", (Files.trashCount > 0 ? Files.trashCount + (Files.trashCount === 1 ? " item" : " items") : "Everything in the Trash") + " will be deleted forever. This cannot be undone.", "Empty Trash", () => view.follow("emptyTrash", {}));
    }

    function restore(paths) {
        if (paths.length)
            follow("restore", {
                "paths": paths
            });
    }

    function copySelection(cut) {
        const paths = selectedPaths();
        if (paths.length === 0)
            return;
        Files.setClip(paths, cut);
        toast((cut ? "Cut " : "Copied ") + paths.length + (paths.length === 1 ? " item" : " items"));
    }

    function paste(dir) {
        const clip = Files.clip;
        const target = dir || folderModel.path;
        if (clip.paths.length === 0 || !target.startsWith("/"))
            return;
        transfer(clip.paths, target, !clip.cut);
        // A cut pastes once; the files are gone from where they were.
        if (clip.cut)
            Files.clip = {
                "paths": [],
                "cut": false
            };
    }

    function copyPaths(paths) {
        Files.request("copyText", {
            "text": paths.join("\n")
        });
        toast(paths.length === 1 ? "Copied the path" : "Copied " + paths.length + " paths");
    }

    function newFolder() {
        if (!canWrite())
            return;
        Files.request("mkdir", {
            "dir": folderModel.path,
            "name": "New folder"
        }, (ok, result) => {
            if (!ok) {
                view.toast(String(result));
                return;
            }
            view.pendingPaths = [result.path];
            view.pendingRename = true;
            view.refresh();
        });
    }

    function newFile() {
        if (!canWrite())
            return;
        Files.request("newFile", {
            "dir": folderModel.path,
            "name": "Untitled"
        }, (ok, result) => {
            if (!ok) {
                view.toast(String(result));
                return;
            }
            view.pendingPaths = [result.path];
            view.pendingRename = true;
            view.refresh();
        });
    }

    function canWrite() {
        return !folderModel.isVirtual && folderModel.path.startsWith("/");
    }

    // Unpacks next to each archive (`smart` or `folder`, PROTOCOL.md
    // "Archives"); what it made gets selected if it is on screen.
    function extract(paths, mode) {
        if (paths.length === 0)
            return;
        follow("extract", {
            "paths": paths,
            "mode": mode
        }, job => {
            if (job.state === "done" && job.results && job.results.length && Files.parentOf(job.results[0]) === folderModel.path) {
                view.pendingPaths = job.results;
                view.refresh();
            }
        });
    }

    // Packs `paths` into this folder (zip or tar.gz), then selects the
    // archive and starts renaming it like New folder.
    function compress(paths, format) {
        const dir = folderModel.path;
        if (paths.length === 0 || !canWrite())
            return;
        follow("compress", {
            "paths": paths,
            "dest": dir,
            "format": format
        }, job => {
            if (job.state === "done" && job.results && job.results.length && dir === folderModel.path) {
                view.pendingPaths = job.results;
                view.pendingRename = true;
                view.refresh();
            }
        });
    }

    function startRename() {
        if (folderModel.isTrash)
            return;
        const entries = selectedEntries();
        const e = entries.length === 1 ? entries[0] : folderModel.entries[current];
        if (e)
            renaming = e.path;
    }

    function commitRename(path, name) {
        renaming = "";
        // The reply reloads the folder anyway.
        staleWhileRenaming = false;
        refocus();
        Files.request("rename", {
            "path": path,
            "name": name
        }, (ok, result) => {
            if (!ok) {
                view.toast(String(result));
                return;
            }
            view.pendingPaths = [result.path];
            view.refresh();
        });
    }

    function cancelRename() {
        renaming = "";
        if (staleWhileRenaming) {
            staleWhileRenaming = false;
            refresh();
        }
        refocus();
    }

    // Shelf

    function addToShelf(paths) {
        if (paths.length === 0)
            return;
        Files.shelfAdd(paths);
        toast("Added " + paths.length + (paths.length === 1 ? " item" : " items") + " to the shelf");
    }

    // Moves (or copies) everything on the shelf here; moved files leave
    // the shelf once the job is done.
    function dropShelf(copy) {
        const paths = Files.shelf.map(item => item.path);
        if (paths.length === 0 || !canWrite())
            return;
        transfer(paths, folderModel.path, copy, job => {
            if (!copy && job.state === "done")
                Files.shelfRemove(paths);
        });
    }

    // Drag and drop

    function startDrag(paths, fromShelf) {
        if (picking)
            return;
        dragPaths = paths;
        dragFromShelf = fromShelf;
        dragging = paths.length > 0;
    }

    function finishDrag(copy) {
        dragCopy = copy;
        if (dragging)
            proxy.Drag.drop();
        dragging = false;
        dragPaths = [];
        dragFromShelf = false;
    }

    function dropOn(dir) {
        const paths = dragPaths;
        const fromShelf = dragFromShelf;
        transfer(paths, dir, dragCopy, job => {
            if (fromShelf && !view.dragCopy && job.state === "done")
                Files.shelfRemove(paths);
        });
    }

    // Overlays

    function quickLookEntries(entries, index) {
        const files = entries.filter(e => e && !e.dir);
        if (files.length === 0)
            return;
        quickLook.show(files, Math.max(0, Math.min(index, files.length - 1)));
    }

    // Quick Look shows the selected files, or every file in the folder
    // starting at the cursor when one or none is selected.
    function quickLookSelection() {
        const chosen = selectedEntries().filter(e => !e.dir);
        if (chosen.length > 1) {
            const at = chosen.findIndex(e => e.path === currentPath);
            quickLookEntries(chosen, Math.max(0, at));
            return;
        }
        const files = folderModel.entries.filter(e => !e.dir);
        const path = chosen.length === 1 ? chosen[0].path : currentPath;
        const at = files.findIndex(e => e.path === path);
        if (at >= 0)
            quickLookEntries(files, at);
    }

    function printPaths(paths) {
        if (picking)
            return;
        if (paths.length)
            printSheet.show(paths);
    }

    function showProperties(entry) {
        if (entry)
            properties.show(entry);
    }

    function openSearch(text) {
        scanning = false;
        renaming = "";
        searching = true;
        search.begin(text);
    }

    function closeSearch() {
        searching = false;
        search.stop();
        refocus();
    }

    function openScanner() {
        if (picking)
            return;
        searching = false;
        scanning = true;
    }

    function eject(place) {
        const inside = folderModel.path === place.path || folderModel.path.startsWith(place.path + "/");
        if (inside)
            navigate(Files.home);
        Files.request("unmount", {
            "device": place.device,
            "eject": true
        }, (ok, result) => {
            view.toast(ok ? place.name + " can be removed" : "Could not eject " + place.name + ": " + result);
        });
    }

    function toast(text) {
        toastLabel.text = text;
        toastTimer.restart();
    }

    function focusContent() {
        if (!searching)
            content.forceActiveFocus();
    }

    // Names of the overlays that are up (for the dev harness).
    function openOverlays() {
        const list = [];
        if (searching)
            list.push("search");
        if (scanning)
            list.push("scan");
        if (quickLook.open)
            list.push("quickLook");
        if (printSheet.open)
            list.push("print");
        if (properties.open)
            list.push("properties");
        if (confirm.open)
            list.push("confirm");
        if (conflict.open)
            list.push("conflict");
        if (menu.open)
            list.push("menu");
        return list;
    }

    // Gives the keyboard back to the search field or the listing once an
    // overlay or inline editor is gone. Deferred: the item that had focus
    // is often being destroyed right now and would take it along.
    function refocus() {
        Qt.callLater(view.focusNow);
    }

    function focusNow() {
        if (menu.open || quickLook.open || printSheet.open || properties.open || confirm.open || renaming !== "")
            return;
        if (pickSave && !searching) {
            nameInput.forceActiveFocus();
            return;
        }
        if (searching)
            search.focusField();
        else
            content.forceActiveFocus();
    }

    function sortBy(key) {
        if (IslaState.filesSort === key)
            IslaState.setFilesPref("filesSortDesc", !IslaState.filesSortDesc);
        else {
            IslaState.setFilesPref("filesSort", key);
            IslaState.setFilesPref("filesSortDesc", key === "modified" || key === "size");
        }
    }

    // Menus

    function openItemMenu(x, y) {
        const entries = selectedEntries();
        if (entries.length === 0)
            return;
        const paths = entries.map(e => e.path);
        const files = entries.filter(e => !e.dir);
        const one = entries.length === 1 ? entries[0] : null;
        const items = [];
        if (picking) {
            items.push({
                "text": one && one.dir ? "Open" : pickAcceptLabel(),
                "glyph": one && one.dir ? FileIcons.open : FileIcons.check,
                "shortcut": "Enter",
                "action": () => view.openSelection()
            });
            if (files.length)
                items.push({
                    "text": "Quick Look",
                    "glyph": FileIcons.eye,
                    "shortcut": "Space",
                    "action": () => view.quickLookSelection()
                });
            items.push({
                "separator": true
            }, {
                "text": paths.length === 1 ? "Copy path" : "Copy paths",
                "glyph": FileIcons.link,
                "shortcut": "Ctrl Shift C",
                "action": () => view.copyPaths(paths)
            }, {
                "text": "Properties",
                "glyph": FileIcons.info,
                "shortcut": "Alt Enter",
                "enabled": one !== null,
                "action": () => view.showProperties(one)
            });
            menu.popup(x, y, items);
            return;
        }
        if (folderModel.isTrash) {
            items.push({
                "text": "Restore",
                "glyph": FileIcons.restore,
                "action": () => view.restore(paths)
            }, {
                "text": "Delete forever",
                "glyph": FileIcons.deleteForever,
                "shortcut": "Del",
                "danger": true,
                "action": () => view.deleteForever(paths)
            }, {
                "separator": true
            }, {
                "text": "Properties",
                "glyph": FileIcons.info,
                "enabled": one !== null,
                "action": () => view.showProperties(one)
            });
            menu.popup(x, y, items);
            return;
        }
        items.push({
            "text": "Open",
            "glyph": FileIcons.open,
            "shortcut": "Enter",
            "action": () => view.openSelection()
        });
        if (one && !one.dir) {
            menuApps = null;
            const asked = one.path;
            Files.request("apps", {
                "path": asked
            }, (ok, result) => {
                if (ok && menu.open && menu.items === items) {
                    view.menuApps = result;
                    menu.refreshSub();
                }
            });
            items.push({
                "text": "Open with",
                "glyph": FileIcons.share,
                "sub": () => view.appItems(asked)
            });
        }
        if (files.length)
            items.push({
                "text": "Quick Look",
                "glyph": FileIcons.eye,
                "shortcut": "Space",
                "action": () => view.quickLookSelection()
            });
        // Archives: unpack (all selected are archives) and pack anything.
        const unpack = files.length === entries.length && files.every(e => e.kind === "archive");
        if (unpack || canWrite())
            items.push({
                "separator": true
            });
        if (unpack)
            items.push({
                "text": "Extract here",
                "glyph": FileIcons.kinds.archive,
                "action": () => view.extract(paths, "smart")
            }, {
                "text": "Extract to folder",
                "glyph": FileIcons.newFolder,
                "action": () => view.extract(paths, "folder")
            });
        if (canWrite())
            items.push({
                "text": "Compress",
                "glyph": FileIcons.kinds.archive,
                "sub": () => [
                    {
                        "text": "Zip archive",
                        "glyph": FileIcons.kinds.archive,
                        "shortcut": ".zip",
                        "action": () => view.compress(paths, "zip")
                    },
                    {
                        "text": "Tar archive",
                        "glyph": FileIcons.kinds.archive,
                        "shortcut": ".tar.gz",
                        "action": () => view.compress(paths, "tar.gz")
                    }
                ]
            });
        items.push({
            "separator": true
        }, {
            "text": "Copy",
            "glyph": FileIcons.copy,
            "shortcut": "Ctrl C",
            "action": () => view.copySelection(false)
        }, {
            "text": "Cut",
            "glyph": FileIcons.cut,
            "shortcut": "Ctrl X",
            "action": () => view.copySelection(true)
        });
        if (one && one.dir && Files.clip.paths.length)
            items.push({
                "text": "Paste into folder",
                "glyph": FileIcons.paste,
                "action": () => view.paste(one.path)
            });
        items.push({
            "text": paths.length === 1 ? "Copy path" : "Copy paths",
            "glyph": FileIcons.link,
            "shortcut": "Ctrl Shift C",
            "action": () => view.copyPaths(paths)
        }, {
            "text": "Add to shelf",
            "glyph": FileIcons.shelf,
            "shortcut": "Ctrl D",
            "action": () => view.addToShelf(paths)
        });
        if (files.length)
            items.push({
                "text": "Print",
                "glyph": FileIcons.printer,
                "shortcut": "Ctrl P",
                "action": () => view.printPaths(files.map(e => e.path))
            });
        items.push({
            "separator": true
        });
        if (one)
            items.push({
                "text": "Rename",
                "glyph": FileIcons.rename,
                "shortcut": "F2",
                "action": () => view.startRename()
            });
        items.push({
            "text": "Move to Trash",
            "glyph": FileIcons.trash,
            "shortcut": "Del",
            "danger": true,
            "action": () => view.trashPaths(paths)
        }, {
            "separator": true
        }, {
            "text": "Properties",
            "glyph": FileIcons.info,
            "shortcut": "Alt Enter",
            "enabled": one !== null,
            "action": () => view.showProperties(one)
        });
        menu.popup(x, y, items);
    }

    function appItems(path) {
        const result = menuApps;
        if (!result)
            return [
                {
                    "header": "Looking for apps\u2026"
                }
            ];
        if (result.apps.length === 0)
            return [
                {
                    "header": "No app opens " + result.mime
                }
            ];
        const items = [
            {
                "header": result.mime
            }
        ];
        for (const app of result.apps)
            items.push({
                "text": app.name,
                "glyph": FileIcons.open,
                "shortcut": app["default"] ? "default" : "",
                "action": () => view.openPaths([path], app.id)
            });
        return items;
    }

    function openFolderMenu(x, y) {
        const items = [];
        if (picking) {
            if ((pickSave || pickFolders) && canWrite())
                items.push({
                    "text": "New folder",
                    "glyph": FileIcons.newFolder,
                    "shortcut": "Ctrl Shift N",
                    "action": () => view.newFolder()
                }, {
                    "separator": true
                });
            items.push({
                "text": "Show hidden files",
                "checked": IslaState.filesHidden,
                "glyph": FileIcons.eyeOff,
                "shortcut": "Ctrl H",
                "action": () => IslaState.setFilesPref("filesHidden", !IslaState.filesHidden)
            });
            if (pickMany)
                items.push({
                    "text": "Select all",
                    "glyph": FileIcons.check,
                    "shortcut": "Ctrl A",
                    "enabled": folderModel.entries.length > 0,
                    "action": () => view.selectAll()
                });
            menu.popup(x, y, items);
            return;
        }
        if (folderModel.isTrash) {
            items.push({
                "text": "Empty Trash",
                "glyph": FileIcons.deleteForever,
                "danger": true,
                "enabled": folderModel.entries.length > 0,
                "action": () => view.emptyTrash()
            });
        } else if (canWrite()) {
            items.push({
                "text": "New folder",
                "glyph": FileIcons.newFolder,
                "shortcut": "Ctrl Shift N",
                "action": () => view.newFolder()
            }, {
                "text": "New empty file",
                "glyph": FileIcons.newFile,
                "action": () => view.newFile()
            }, {
                "separator": true
            }, {
                "text": "Paste",
                "glyph": FileIcons.paste,
                "shortcut": "Ctrl V",
                "enabled": Files.clip.paths.length > 0,
                "action": () => view.paste()
            }, {
                "text": "Drop the shelf here",
                "glyph": FileIcons.shelf,
                "shortcut": "Ctrl Shift V",
                "enabled": Files.shelf.length > 0,
                "action": () => view.dropShelf(false)
            });
        }
        if (items.length)
            items.push({
                "separator": true
            });
        items.push({
            "text": "Show hidden files",
            "checked": IslaState.filesHidden,
            "glyph": FileIcons.eyeOff,
            "shortcut": "Ctrl H",
            "action": () => IslaState.setFilesPref("filesHidden", !IslaState.filesHidden)
        }, {
            "text": "Select all",
            "glyph": FileIcons.check,
            "shortcut": "Ctrl A",
            "enabled": folderModel.entries.length > 0,
            "action": () => view.selectAll()
        });
        if (canWrite())
            items.push({
                "separator": true
            }, {
                "text": "Copy folder path",
                "glyph": FileIcons.link,
                "action": () => view.copyPaths([folderModel.path])
            }, {
                "text": "Properties",
                "glyph": FileIcons.info,
                "action": () => Files.request("stat", {
                        "path": folderModel.path
                    }, (ok, result) => {
                        if (ok)
                            view.showProperties(result);
                    })
            });
        menu.popup(x, y, items);
    }

    function openSortMenu(x, y) {
        const key = IslaState.filesSort;
        const desc = IslaState.filesSortDesc;
        const by = (k, label) => ({
                "text": label,
                "checked": key === k,
                "action": () => {
                    IslaState.setFilesPref("filesSort", k);
                }
            });
        menu.popup(x, y, [
            {
                "header": "Sort by"
            },
            by("name", "Name"),
            by("modified", "Modified"),
            by("size", "Size"),
            by("kind", "Kind"),
            {
                "separator": true
            },
            {
                "text": "Ascending",
                "checked": !desc,
                "action": () => IslaState.setFilesPref("filesSortDesc", false)
            },
            {
                "text": "Descending",
                "checked": desc,
                "action": () => IslaState.setFilesPref("filesSortDesc", true)
            }
        ]);
    }

    // Keyboard

    function moveCursor(delta, extend) {
        const n = folderModel.entries.length;
        if (n === 0)
            return;
        const from = current < 0 ? (delta > 0 ? -1 : n) : current;
        const to = Math.max(0, Math.min(n - 1, from + delta));
        if (extend) {
            if (anchor < 0)
                anchor = current < 0 ? to : current;
            const keep = anchor;
            selectRange(to);
            anchor = keep;
        } else {
            selectOnly(to);
        }
    }

    function handleKey(event) {
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        const grid = IslaState.filesView === "grid";
        const columns = grid ? gridView.columns : 1;
        const key = event.key;

        if (picking) {
            const decided = handlePickKey(event);
            if (decided !== undefined)
                return decided;
        }

        // The scanner gets the keys first (Esc discards its session and
        // closes it); only shortcuts get past it, so typing never starts
        // a search behind it.
        if (scanning) {
            if (scanner.item && scanner.item.handleKey(event))
                return true;
            if (!ctrl && !alt)
                return false;
        }

        // Keys a text field passed on (Up in a rename field, Backspace in
        // an empty search) must not act on the listing behind it.
        if (renaming !== "" && !ctrl)
            return false;
        if (searching && !ctrl && !alt)
            return false;

        if (alt) {
            if (key === Qt.Key_Left)
                goBack();
            else if (key === Qt.Key_Right)
                goForward();
            else if (key === Qt.Key_Up)
                goUp();
            else if (key === Qt.Key_Return || key === Qt.Key_Enter)
                showProperties(selectedEntries()[0] || folderModel.entries[current]);
            else
                return false;
            return true;
        }

        if (ctrl) {
            switch (key) {
            case Qt.Key_A:
                selectAll();
                break;
            case Qt.Key_C:
                if (shift)
                    copyPaths(selectedPaths().length ? selectedPaths() : [folderModel.path]);
                else
                    copySelection(false);
                break;
            case Qt.Key_X:
                if (!folderModel.isTrash)
                    copySelection(true);
                break;
            case Qt.Key_V:
                if (shift)
                    dropShelf(false);
                else
                    paste();
                break;
            case Qt.Key_N:
                if (shift)
                    newFolder();
                break;
            case Qt.Key_D:
                addToShelf(selectedPaths());
                break;
            case Qt.Key_S:
                if (shift)
                    shelfOpen = !shelfOpen;
                break;
            case Qt.Key_L:
                pathBar.edit();
                break;
            case Qt.Key_F:
                openSearch("");
                break;
            case Qt.Key_H:
                IslaState.setFilesPref("filesHidden", !IslaState.filesHidden);
                break;
            case Qt.Key_P:
                printPaths(selectedEntries().filter(e => !e.dir).map(e => e.path));
                break;
            case Qt.Key_R:
                refresh();
                break;
            case Qt.Key_1:
                IslaState.setFilesPref("filesView", "list");
                break;
            case Qt.Key_2:
                IslaState.setFilesPref("filesView", "grid");
                break;
            default:
                return false;
            }
            return true;
        }

        switch (key) {
        case Qt.Key_Escape:
            if (scanning)
                scanning = false;
            else if (selectedCount > 0)
                clearSelection();
            else
                IslaState.closeFiles();
            return true;
        case Qt.Key_Up:
            moveCursor(-columns, shift);
            return true;
        case Qt.Key_Down:
            moveCursor(columns, shift);
            return true;
        case Qt.Key_Left:
            if (!grid)
                return false;
            moveCursor(-1, shift);
            return true;
        case Qt.Key_Right:
            if (!grid)
                return false;
            moveCursor(1, shift);
            return true;
        case Qt.Key_PageUp:
            moveCursor(-columns * 8, shift);
            return true;
        case Qt.Key_PageDown:
            moveCursor(columns * 8, shift);
            return true;
        case Qt.Key_Home:
            moveCursor(-folderModel.entries.length, shift);
            return true;
        case Qt.Key_End:
            moveCursor(folderModel.entries.length, shift);
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            openSelection();
            return true;
        case Qt.Key_Backspace:
            goUp();
            return true;
        case Qt.Key_Delete:
            if (shift || folderModel.isTrash)
                deleteForever(selectedPaths());
            else
                trashPaths(selectedPaths());
            return true;
        case Qt.Key_F2:
            startRename();
            return true;
        case Qt.Key_F5:
            refresh();
            return true;
        case Qt.Key_Space:
            quickLookSelection();
            return true;
        }

        // Any printable character starts a search with it ("/" or "~"
        // start a path).
        if (event.text.length === 1 && event.text.charCodeAt(0) > 32 && !(event.modifiers & Qt.MetaModifier)) {
            openSearch(event.text);
            return true;
        }
        return false;
    }

    FolderModel {
        id: folderModel

        hidden: IslaState.filesHidden
        sortKey: IslaState.filesSort
        sortDesc: IslaState.filesSortDesc
        filter: view.picking ? view.pickFilterFor(view.pickFilter, view.pickFolders) : null
        onLoaded: reload => view.folderLoaded(reload)
    }

    Connections {
        target: Files

        function onDirChanged(path) {
            if (path !== folderModel.path || !view.shown)
                return;
            // A reload with changes resets the views and would drop the
            // rename field; it waits for the edit to end.
            if (view.renaming !== "")
                view.staleWhileRenaming = true;
            else
                view.refresh();
        }

        function onShowingChanged() {
            view.takeRequests();
        }

        function onJobEvent(job) {
            if (job.state !== "done" && job.state !== "failed" && job.state !== "cancelled")
                return;
            // Trash counts live with the places.
            if (job.kind === "trash" || job.kind === "delete" || job.kind === "restore" || job.kind === "emptyTrash")
                Files.refreshPlaces();
            const then = view.followups[job.job];
            if (then) {
                const next = Object.assign({}, view.followups);
                delete next[job.job];
                view.followups = next;
                then(job);
            }
            if (job.state === "failed" && view.shown)
                view.toast(job.error);
        }
    }

    // The first job waiting for an answer about a name clash.
    readonly property var conflictJob: {
        for (const id in Files.jobs)
            if (Files.jobs[id].state === "conflict")
                return Files.jobs[id];
        return null;
    }

    // The mouse's side buttons walk the history anywhere over the view.
    // Nothing under them takes these buttons; open sheets and menus catch
    // all buttons first, and Quick Look keeps them to itself.
    TapHandler {
        acceptedButtons: Qt.BackButton | Qt.ForwardButton
        enabled: !quickLook.open
        onTapped: (eventPoint, button) => {
            if (button === Qt.BackButton)
                view.goBack();
            else
                view.goForward();
        }
    }

    Reveal {
        id: frame

        shown: view.shown
        delay: 60
        inDuration: 340
        fromScale: 0.97
        transformOrigin: Item.Top
        x: 10
        y: 6
        width: parent.width - 20
        height: parent.height - y - 10

        Sidebar {
            id: sidebar

            width: view.sidebarWidth
            height: parent.height
            desk: view
        }

        Item {
            id: main

            x: sidebar.width + 12
            width: frame.width - x - (view.shelfOpen ? view.shelfWidth + 10 : 0)
            height: parent.height

            // Toolbar: history, path, then the view's own buttons.
            Item {
                id: toolbar

                width: parent.width
                height: 40

                Row {
                    id: history

                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    IconButton {
                        glyph: FileIcons.back
                        label: "Back"
                        enabled: view.back.length > 0
                        onClicked: view.goBack()
                    }
                    IconButton {
                        glyph: FileIcons.forward
                        label: "Forward"
                        enabled: view.forward.length > 0
                        onClicked: view.goForward()
                    }
                }

                PathBar {
                    id: pathBar

                    anchors.left: history.right
                    anchors.leftMargin: 10
                    anchors.right: tools.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    desk: view
                }

                Row {
                    id: tools

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    // A search field look-alike when there is room, else
                    // a button; both open the search panel.
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: main.width > 640
                        width: 180
                        height: 34
                        radius: 17
                        color: searchMouse.containsMouse ? Theme.fillHover : Theme.fill

                        Glyph {
                            id: searchGlyph

                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: FileIcons.search
                            size: 16
                            color: Theme.inkDim
                        }
                        Text {
                            anchors.left: searchGlyph.right
                            anchors.leftMargin: 8
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Search in " + (folderModel.path === Files.home || folderModel.isVirtual ? "Home" : Files.baseName(folderModel.path))
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.inkFaint
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            id: searchMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: view.searching ? view.closeSearch() : view.openSearch("")
                        }
                    }
                    IconButton {
                        visible: main.width <= 640
                        glyph: FileIcons.search
                        label: "Search"
                        on: view.searching
                        onClicked: view.searching ? view.closeSearch() : view.openSearch("")
                    }

                    // List or grid, as one segmented control.
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 74
                        height: 36
                        radius: 18
                        color: Theme.fill

                        Row {
                            anchors.centerIn: parent
                            spacing: 2

                            IconButton {
                                diameter: 32
                                glyph: FileIcons.list
                                label: "List"
                                on: IslaState.filesView === "list"
                                onClicked: IslaState.setFilesPref("filesView", "list")
                            }
                            IconButton {
                                diameter: 32
                                glyph: FileIcons.grid
                                label: "Grid"
                                on: IslaState.filesView === "grid"
                                onClicked: IslaState.setFilesPref("filesView", "grid")
                            }
                        }
                    }
                    IconButton {
                        id: sortButton

                        glyph: IslaState.filesSortDesc ? FileIcons.sortDown : FileIcons.sortUp
                        label: "Sort"
                        onClicked: {
                            const pos = mapToItem(view, 0, height + 4);
                            view.openSortMenu(pos.x - 160, pos.y);
                        }
                    }
                    IconButton {
                        glyph: IslaState.filesHidden ? FileIcons.eye : FileIcons.eyeOff
                        label: "Hidden files"
                        on: IslaState.filesHidden
                        onClicked: IslaState.setFilesPref("filesHidden", !IslaState.filesHidden)
                    }
                    IconButton {
                        visible: !folderModel.isTrash && !view.picking
                        enabled: view.canWrite()
                        glyph: FileIcons.newFolder
                        label: "New folder"
                        onClicked: view.newFolder()
                    }
                    DeskButton {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: folderModel.isTrash && !view.picking
                        enabled: folderModel.entries.length > 0
                        text: "Empty Trash"
                        danger: true
                        fontSize: 12
                        onClicked: view.emptyTrash()
                    }
                    IconButton {
                        id: shelfButton

                        visible: !view.picking
                        glyph: FileIcons.shelf
                        label: "Shelf"
                        on: view.shelfOpen
                        badge: Files.shelf.length
                        dropHot: shelfDrop.containsDrag
                        onClicked: view.shelfOpen = !view.shelfOpen

                        DropArea {
                            id: shelfDrop

                            anchors.fill: parent
                            keys: ["isla-files"]
                            enabled: !view.dragFromShelf
                            onDropped: drag => {
                                view.addToShelf(view.dragPaths);
                                drag.accept();
                            }
                        }
                    }
                }
            }

            // The content: listing, search or scanner.
            // A plain Item, not a FocusScope: forceActiveFocus must land on
            // it, not on whichever child had focus last (a list delegate
            // would let ListView eat the arrow keys).
            Item {
                id: content

                anchors.top: toolbar.bottom
                anchors.topMargin: 8
                anchors.bottom: jobs.top
                width: parent.width
                focus: true

                Keys.onPressed: event => {
                    if (view.handleKey(event))
                        event.accepted = true;
                }

                FileList {
                    id: list

                    anchors.fill: parent
                    visible: !view.searching && !view.scanning && active
                    active: IslaState.filesView !== "grid"
                    desk: view
                    bandEnabled: !view.picking || view.pickMany
                }

                FileGrid {
                    id: gridView

                    anchors.fill: parent
                    visible: !view.searching && !view.scanning && active
                    active: IslaState.filesView === "grid"
                    desk: view
                    bandEnabled: !view.picking || view.pickMany
                }

                // Empty folder, error, or the core missing.
                Column {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 40, 360)
                    spacing: 8
                    visible: !view.searching && !view.scanning && folderModel.entries.length === 0 && (!folderModel.loading || Files.failed)

                    Glyph {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Files.failed || folderModel.error !== "" ? FileIcons.info : (folderModel.isTrash ? FileIcons.trash : FileIcons.kinds.folder)
                        size: 40
                        color: Theme.inkFaint
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: Files.failed ? "Files could not start its helper (isla-files)." : (folderModel.error !== "" ? folderModel.error : (folderModel.isTrash ? "The Trash is empty" : (folderModel.isRecent ? "Nothing opened recently" : "This folder is empty")))
                        font.family: Theme.font
                        font.pixelSize: 14
                        color: Theme.inkDim
                        renderType: Text.NativeRendering
                    }
                }

                SearchPanel {
                    id: search

                    anchors.fill: parent
                    visible: view.searching
                    desk: view
                }

                Loader {
                    id: scanner

                    anchors.fill: parent
                    active: view.scanning

                    sourceComponent: ScanView {
                        folder: folderModel.path.startsWith("/") && folderModel.writable ? folderModel.path : Files.home + "/Documents"
                        onOpenFolder: path => view.navigate(path)
                        onClosed: {
                            view.scanning = false;
                            view.refocus();
                        }
                    }
                }
            }

            JobStrip {
                id: jobs

                anchors.bottom: status.top
                width: parent.width
            }

            // Status line: counts on the left, key hints on the right.
            Item {
                id: status

                anchors.bottom: pickBar.top
                width: parent.width
                height: 30
                visible: !view.searching

                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        const n = folderModel.entries.length;
                        if (view.selectedCount === 0)
                            return folderModel.loading && n === 0 ? "" : n + (n === 1 ? " item" : " items");
                        let bytes = 0;
                        let dirs = 0;
                        for (const e of folderModel.entries)
                            if (view.selection[e.path]) {
                                if (e.dir)
                                    dirs++;
                                else
                                    bytes += e.size;
                            }
                        return view.selectedCount + " selected" + (view.selectedCount > dirs ? ", " + Files.formatSize(bytes) : "");
                    }
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    visible: main.width > 560 && !view.picking

                    KeyHint {
                        keys: ["Space"]
                        text: "Quick Look"
                    }
                    KeyHint {
                        keys: view.shelfOpen ? ["Ctrl", "Shift", "V"] : ["Ctrl", "A"]
                        text: view.shelfOpen ? "Drop the shelf here" : "Select all"
                    }
                    KeyHint {
                        keys: view.shelfOpen ? ["Ctrl", "D"] : ["Ctrl", "L"]
                        text: view.shelfOpen ? "Add to shelf" : "Type a path"
                    }
                }
            }

            // The pick's bar: what the app asked for, the name to save as,
            // the filter, and the answer.
            Item {
                id: pickBar

                anchors.bottom: parent.bottom
                width: parent.width
                height: view.picking ? 52 : 0
                visible: view.picking

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.fill
                }

                Text {
                    id: pickTitle

                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 3
                    width: Math.min(implicitWidth, view.pickSave ? 160 : pickButtons.x - 24)
                    text: view.pickTitle()
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }

                Rectangle {
                    id: nameBox

                    anchors.left: pickTitle.right
                    anchors.leftMargin: 14
                    anchors.right: pickButtons.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: pickTitle.verticalCenter
                    height: 34
                    radius: 17
                    visible: view.pickSave
                    color: Theme.fill
                    border.width: view.pickError !== "" || nameInput.activeFocus ? 1 : 0
                    border.color: view.pickError !== "" ? Theme.danger : Theme.accent

                    TextInput {
                        id: nameInput

                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.right: pickErrorText.visible ? pickErrorText.left : parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        clip: true
                        font.family: Theme.font
                        font.pixelSize: 13
                        color: Theme.ink
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.onAccent
                        selectByMouse: true
                        renderType: Text.NativeRendering
                        onTextChanged: view.pickError = ""
                        Keys.onPressed: event => {
                            if (view.handleNameKey(event))
                                event.accepted = true;
                        }
                    }

                    Text {
                        id: pickErrorText

                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        visible: view.pickError !== ""
                        text: view.pickError
                        font.family: Theme.font
                        font.pixelSize: 12
                        color: Theme.danger
                        renderType: Text.NativeRendering
                    }
                }

                Row {
                    id: pickButtons

                    anchors.right: parent.right
                    anchors.rightMargin: 2
                    anchors.verticalCenter: pickTitle.verticalCenter
                    spacing: 8

                    // The filter, a chip that opens the app's list.
                    Rectangle {
                        id: filterChip

                        anchors.verticalCenter: parent.verticalCenter
                        visible: view.picking && view.pickSpec.filters.length > 0 && !view.pickFolders
                        width: filterRow.implicitWidth + 28
                        height: 34
                        radius: 17
                        color: filterMouse.containsMouse ? Theme.fillHover : Theme.fill

                        Row {
                            id: filterRow

                            anchors.centerIn: parent
                            spacing: 6

                            Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                text: FileIcons.filter
                                size: 15
                                color: Theme.inkDim
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, 130)
                                text: view.pickFilterName()
                                elide: Text.ElideRight
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: Theme.ink
                                renderType: Text.NativeRendering
                            }
                            Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                text: FileIcons.chevronDown
                                size: 12
                                color: Theme.inkDim
                            }
                        }

                        MouseArea {
                            id: filterMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const pos = filterChip.mapToItem(view, filterChip.width, 0);
                                view.openPickFilterMenu(pos.x, pos.y);
                            }
                        }
                    }
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: view.pickSave || view.pickFolders
                        enabled: view.canWrite()
                        glyph: FileIcons.newFolder
                        label: "New folder"
                        onClicked: view.newFolder()
                    }
                    DeskButton {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Cancel"
                        onClicked: view.cancelPick()
                    }
                    DeskButton {
                        anchors.verticalCenter: parent.verticalCenter
                        text: view.pickAcceptLabel()
                        primary: true
                        enabled: view.pickReady
                        onClicked: view.pickAccept()
                    }
                }
            }
        }

        ShelfPanel {
            anchors.right: parent.right
            width: view.shelfWidth
            height: parent.height
            visible: view.shelfOpen
            desk: view
        }
    }

    // Overlays, innermost last.

    QuickLook {
        id: quickLook

        anchors.fill: parent
        z: 40
        onMoved: index => {
            const e = quickLook.entry;
            if (!e)
                return;
            const i = folderModel.entries.findIndex(x => x.path === e.path);
            if (i >= 0)
                view.selectOnly(i);
        }
        onClosed: view.refocus()
    }

    PrintSheet {
        id: printSheet

        anchors.fill: parent
        z: 45
        onClosed: view.refocus()
    }

    PropertiesSheet {
        id: properties

        onOpenChanged: if (!open) view.refocus()
    }

    ConfirmSheet {
        id: confirm

        onOpenChanged: if (!open) view.refocus()
    }

    ConflictSheet {
        id: conflict

        job: view.conflictJob
        open: view.shown && view.conflictJob !== null
        onOpenChanged: if (!open) view.refocus()
    }

    ContextMenu {
        id: menu

        onClosed: view.refocus()
    }

    // What a drag carries: the first file's glyph and the count.
    Rectangle {
        id: proxy

        visible: view.dragging
        width: 34
        height: 34
        radius: 10
        z: 100
        color: Qt.tint(Theme.pill, Qt.alpha(Theme.ink, 0.16))
        border.width: 1
        border.color: Qt.alpha(Theme.ink, 0.2)
        Drag.active: view.dragging
        Drag.keys: ["isla-files"]
        Drag.hotSpot.x: 14
        Drag.hotSpot.y: 14

        Glyph {
            anchors.centerIn: parent
            text: FileIcons.kinds[view.dragPaths.length && folderModel.entries.find(e => e.path === view.dragPaths[0]) ? folderModel.entries.find(e => e.path === view.dragPaths[0]).kind : "other"]
            size: 18
            color: Theme.ink
        }

        Rectangle {
            x: parent.width - 10
            y: -8
            width: Math.max(height, countText.implicitWidth + 8)
            height: 18
            radius: 9
            color: Theme.accent

            Text {
                id: countText

                anchors.centerIn: parent
                text: view.dragPaths.length
                font.family: Theme.font
                font.pixelSize: 11
                font.weight: Font.Bold
                color: Theme.onAccent
                renderType: Text.NativeRendering
            }
        }
    }

    Rectangle {
        id: toastBox

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 54
        width: Math.min(toastLabel.implicitWidth + 32, parent.width - 80)
        height: 36
        radius: 18
        z: 90
        color: Qt.tint(Theme.pill, Qt.alpha(Theme.ink, 0.16))
        opacity: toastTimer.running ? 1 : 0
        visible: opacity > 0.01

        Text {
            id: toastLabel

            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 32)
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: 13
            color: Theme.ink
            renderType: Text.NativeRendering
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 180
            }
        }
    }

    Timer {
        id: toastTimer

        interval: 2600
    }
}
