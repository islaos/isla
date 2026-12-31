// "hello <name>" in the launcher.
import QtQuick
import qs.plugin

PluginSource {
    function search(query) {
        const found = query.match(/^hello\s+(\S.*)$/i);
        if (!found)
            return [];
        return [
            {
                title: plugin.tr("sayHelloTo").arg(found[1]),
                sub: plugin.tr("source"),
                glyph: "\u{F1CB}",
                who: found[1]
            }
        ];
    }

    function activate(result) {
        plugin.helper.request("greet", {
            who: result.who
        });
    }
}
