// Find's core requests: cancelling a search, path completion, recents and starting a streamed search.

function stop(finder, files) {
    if (finder.search > 0 && !finder.done)
        files.request("cancelSearch", {
            search: finder.search,
        });
    finder.search = 0;
    finder.done = true;
}

function complete(finder, files) {
    files.request(
        "complete",
        {
            prefix: finder.query,
        },
        (ok, result) => {
            if (ok && finder.query === finder.fieldText) {
                finder.completions = result.matches;
                finder.completionDir = result.dir;
            }
        }
    );
}

function loadRecents(finder, files) {
    files.request(
        "recents",
        {
            limit: 50,
        },
        (ok, result) => {
            if (ok) finder.recents = result.entries;
        }
    );
}

function startSearch(finder, files, hidden) {
    finder.hits = [];
    finder.done = false;
    const asked = finder.query;
    files.request(
        "search",
        {
            query: asked,
            root: finder.root,
            content: finder.content,
            hidden: hidden,
            limit: 200,
        },
        (ok, result) => {
            if (!ok || asked !== finder.query) {
                if (ok)
                    files.request("cancelSearch", {
                        search: result.search,
                    });
                return;
            }
            finder.search = result.search;
        }
    );
}
