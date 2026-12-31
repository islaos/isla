pragma ComponentBehavior: Bound

// The Wallhaven API key in the keyring: saved or removed from the key form, and probed for when the form opens.
import QtQuick
import qs.services.core
import "words.js" as Words

QtObject {
    id: root

    // The Wallhaven singleton: its keyed and keyring flags and filters.
    required property var wh

    // Saves the key in the keyring ("" removes it), then searches again
    // with it. cb(error words, "" when it worked).
    function setKey(key, cb) {
        IslaSystem.request("wallhavenKey", {
            key: key
        }, (ok, result) => {
            if (!ok) {
                if (result === "keyring")
                    wh.keyring = false;
                cb(Words.keyError(result));
                return;
            }
            wh.keyed = result.stored;
            if (!result.stored && wh.filters.nsfw)
                wh.filters.nsfw = false;
            cb("");
            wh.notice(result.stored ? qsTrId("wallhaven.wallhavenKeyring.apiKeyKeptInThe") : qsTrId("wallhaven.wallhavenKeyring.apiKeyRemoved"));
            wh.search();
        });
    }

    // Whether a keyring answers, asked when the key form opens (the key
    // itself never comes back); `keyring` false greys out Save.
    function probeKeyring() {
        IslaSystem.request("wallhavenKeyring", {}, (ok, result) => {
            if (!ok)
                return;
            wh.keyring = result.keyring;
            // The key went away (removed elsewhere, no keyring): NSFW
            // results already shown go with it.
            const lost = wh.keyed && !result.keyed;
            wh.keyed = result.keyed;
            if (lost && wh.filters.nsfw)
                wh.search();
        });
    }
}
