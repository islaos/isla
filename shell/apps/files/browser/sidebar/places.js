// The places column's groups: home and recent, folders, drives with Trash, Google accounts and the scanner.
.pragma library
.import "../../../../services/i18n/fill.js" as Fill

// `places` is Files.places; `picking` hides the Google Drive group.
// The core names Home, Recent and Trash in English; other places carry their folder's or device's name.
function named(place) {
    const names = {
        home: qsTrId("files.places.home"),
        recent: qsTrId("files.places.recent"),
        trash: qsTrId("files.places.trash"),
    };
    return Object.assign({}, place, { name: names[place.kind] });
}

function mountError(name, result) {
    return Fill.fill(qsTrId("files.places.couldNotMount"), [name, result]);
}

function groups(places, picking) {
    const top = [],
        folders = [],
        drives = [],
        accounts = [];
    let trash = null;
    for (const place of places) {
        if (place.kind === "home" || place.kind === "recent") top.push(named(place));
        else if (place.kind === "user" || place.kind === "bookmark") folders.push(place);
        else if (place.kind === "trash") trash = named(place);
        else if (place.kind === "cloud") accounts.push(place);
        else drives.push(place);
    }
    if (trash) drives.push(trash);
    if (!accounts.length)
        accounts.push({
            name: qsTrId("files.places.connectAccount"),
            path: "",
            icon: "plus",
            kind: "connect",
            mounted: true,
        });
    const list = [
        {
            title: "",
            places: top,
        },
    ];
    if (folders.length)
        list.push({
            title: qsTrId("files.places.folders"),
            places: folders,
        });
    if (drives.length)
        list.push({
            title: qsTrId("files.places.drives"),
            places: drives,
        });
    if (!picking)
        list.push({
            title: "Google Drive", // i18n: not text
            places: accounts,
        });
    list.push({
        title: qsTrId("files.places.devices"),
        places: [
            {
                name: qsTrId("files.places.scanner"),
                path: "",
                icon: "scanner",
                kind: "scanner",
                mounted: true,
            },
        ],
    });
    return list;
}
