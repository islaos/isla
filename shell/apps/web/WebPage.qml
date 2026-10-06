pragma Singleton

// Page helpers shared by the web apps: URL parts, style injection, the user agent and spell checking.

import QtQuick
import Quickshell

Singleton {
    function hostOf(url) {
        const m = /^[a-z][a-z0-9+.-]*:\/\/([^/:?#]*)/i.exec(String(url));
        return m ? m[1].toLowerCase() : "";
    }

    function decodeComponent(s) {
        try {
            return decodeURIComponent(s.replace(/\+/g, " "));
        } catch (e) {
            return s;
        }
    }

    // A link's query string as an object of decoded values.
    function queryOf(query) {
        const out = {};
        for (const pair of String(query).split("&")) {
            if (pair === "")
                continue;
            const at = pair.indexOf("=");
            out[decodeComponent(at < 0 ? pair : pair.substring(0, at))] = at < 0 ? "" : decodeComponent(pair.substring(at + 1));
        }
        return out;
    }

    // JS that puts `text` in the <style id=`id`> on <html>, creating it if
    // needed. A <style> rather than inline properties: WhatsApp owns the
    // style attribute of <html> (it writes its splash colors there).
    function styleScript(id, text) {
        return `(() => {
    const put = () => {
        let el = document.getElementById(${JSON.stringify(id)});
        if (!el) {
            el = document.createElement("style");
            el.id = ${JSON.stringify(id)};
            document.documentElement.appendChild(el);
        }
        if (el.textContent !== ${JSON.stringify(text)})
            el.textContent = ${JSON.stringify(text)};
    };
    if (document.documentElement)
        put();
    else
        new MutationObserver((_, observer) => {
            if (document.documentElement) {
                observer.disconnect();
                put();
            }
        }).observe(document, { childList: true });
})();`;
    }

    // JS that sets or clears class `name` on <html>, the switch for
    // styles that only apply in a mode (`html.isla-demo`, Demo).
    function classScript(name, on) {
        return `(() => {
    const put = () => document.documentElement.classList.toggle(${JSON.stringify(name)}, ${on ? "true" : "false"});
    if (document.documentElement)
        put();
    else
        new MutationObserver((_, observer) => {
            if (document.documentElement) {
                observer.disconnect();
                put();
            }
        }).observe(document, { childList: true });
})();`;
    }

    // A desktop Chrome user agent for the engine's own Chromium: WhatsApp
    // turns away anything that names QtWebEngine. The major version comes
    // from the engine, so it never claims a Chrome it is not.
    function chromeUserAgent(agent) {
        return agent.replace(/ QtWebEngine\/\S+/, "").replace(/Chrome\/(\d+)[\d.]*/, "Chrome/$1.0.0.0");
    }

    // Spell checks `profile`'s pages in Brazilian Portuguese and US English
    // at once: a word is marked only when neither knows it. The dictionaries
    // come from QTWEBENGINE_DICTIONARIES_PATH (packages/web-dictionaries).
    function checkSpelling(profile) {
        profile.spellCheckLanguages = ["pt-BR", "en-US"];
        profile.spellCheckEnabled = true;
    }
}
