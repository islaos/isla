/*
 * A plugin page's script, first partial: what the plugin's own script and
 * the shared partials after it use (WebSources joins them in one function).
 */
if (window.__isla) window.__isla.dispose();

const cleanups = [];

const listen = (target, type, handler, options) => {
    target.addEventListener(type, handler, options);
    cleanups.push(() => target.removeEventListener(type, handler, options));
};

const isla = {
    // To the PluginWebView's `message` signal, as JSON.
    send: (value) => console.info(`isla:message:${JSON.stringify(value)}`),
};
