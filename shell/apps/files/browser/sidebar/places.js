// The places column's groups: home and recent, folders, drives with Trash, Google accounts and the scanner.
.pragma library

// `places` is Files.places; `picking` hides the Google Drive group.
function groups(places, picking) {
    const top = [], folders = [], drives = [], accounts = [];
    let trash = null;
    for (const place of places) {
        if (place.kind === "home" || place.kind === "recent")
            top.push(place);
        else if (place.kind === "user" || place.kind === "bookmark")
            folders.push(place);
        else if (place.kind === "trash")
            trash = place;
        else if (place.kind === "cloud")
            accounts.push(place);
        else
            drives.push(place);
    }
    if (trash)
        drives.push(trash);
    if (!accounts.length)
        accounts.push({
            "name": "Connect account",
            "path": "",
            "icon": "plus",
            "kind": "connect",
            "mounted": true
        });
    const list = [
        {
            "title": "",
            "places": top
        }
    ];
    if (folders.length)
        list.push({
            "title": "Folders",
            "places": folders
        });
    if (drives.length)
        list.push({
            "title": "Drives",
            "places": drives
        });
    if (!picking)
        list.push({
            "title": "Google Drive",
            "places": accounts
        });
    list.push({
        "title": "Devices",
        "places": [
            {
                "name": "Scanner",
                "path": "",
                "icon": "scanner",
                "kind": "scanner",
                "mounted": true
            }
        ]
    });
    return list;
}
