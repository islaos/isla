pragma ComponentBehavior: Bound

// The Steam Web API key in the keyring: saved or removed from the key form, and probed for when the page shows.
import QtQuick
import qs.services.core
import "words.js" as Words

QtObject {
    id: root

    // The Workshop singleton: its keyed and keyring flags and results.
    required property var wk

    function setKey(key, cb) {
        IslaSystem.request("workshopKey", {
            key: key
        }, (ok, result) => {
            if (!ok) {
                if (result === "keyring")
                    wk.keyring = false;
                cb(Words.keyError(result));
                return;
            }
            wk.keyed = result.stored;
            cb("");
            wk.notice(result.stored ? qsTrId("workshop.workshopKey.apiKeyKeptInThe") : qsTrId("workshop.workshopKey.apiKeyRemoved"));
            // Without a key the search answers noKey: the form again.
            wk.search();
        });
    }

    // Whether a keyring answers and holds a key (the key itself never
    // comes back). A key gone since the last search (removed elsewhere)
    // takes its results with it, and the page asks for one.
    function probeKeyring() {
        IslaSystem.request("workshopKeyring", {}, (ok, result) => {
            if (!ok)
                return;
            wk.keyring = result.keyring;
            wk.keyed = result.keyed;
            if (!result.keyed && wk.results.count > 0) {
                ++wk.generation;
                wk.searching = false;
                wk.reset();
                wk.failed("noKey");
            }
        });
    }
}
