// The backup records SetupSheet starts from and saves.
.pragma library

// A new backup of the folder at `path`, on the first account still signed in.
function fresh(path, accounts, dest) {
    const usable = accounts.find(p => p.state !== "signedOut") || accounts[0];
    return {
        "id": "",
        "source": path,
        "remote": usable ? usable.device : "",
        "dest": dest,
        "mode": "copy",
        "daily": "03:00"
    };
}

// The record to save for the sheet's choices; a new backup left on the
// default folder sends no `dest`, and Packed always uses its repository.
function draft(sheet) {
    const result = {
        "source": sheet.source,
        "remote": sheet.remote,
        "dest": sheet.mode === "packed" ? sheet.packedDest : (sheet.backupId || sheet.picked ? sheet.dest : ""),
        "mode": sheet.mode,
        "daily": sheet.daily
    };
    if (sheet.backupId)
        result.id = sheet.backupId;
    return result;
}
