// A thin agent-browser session: open a story, read its state, screenshot it, close.
import { runAsync, until, sleep } from "./run.mjs";

const BIN = process.env.AGENT_BROWSER_BIN || "agent-browser";

export class Browser {
  constructor(name) {
    this.name = name;
  }

  cmd(...args) {
    return runAsync(BIN, ["--session", this.name, ...args.map(String)], { timeout: 60000 });
  }

  /**
   * Sets the page size and reads it back, since the browser may still be
   * starting: a session left at its default size fails every later shot.
   */
  async viewport(width, height, { tries = 5, step = 1000 } = {}) {
    let last;
    const fits = async () => {
      last = await this.cmd("set", "viewport", width, height);
      const page = await this.eval("[innerWidth, innerHeight]");
      return page?.[0] === width && page?.[1] === height;
    };
    if (!(await until(fits, tries * step, step)))
      throw new Error(`${this.name}: viewport not set: ${last.err || last.out}`);
  }

  /** Evaluates JS in the page; `expr` must return a JSON-able value. */
  async eval(expr) {
    const r = await this.cmd("eval", `JSON.stringify(${expr})`);
    try {
      return JSON.parse(JSON.parse(r.out));
    } catch {
      return null;
    }
  }

  /** Opens a story's iframe (frozen clock, dark theme) and waits until it rendered or errored. */
  async openStory(base, id, theme = "dark") {
    await this.cmd("errors", "--clear");
    const globals = encodeURIComponent(`islaTheme:${theme};islaTime:0.4`);
    await this.cmd("open", `${base}/iframe.html?id=${id}&viewMode=story&globals=${globals}`);
    const probe = "({n: document.querySelector('#storybook-root')?.children.length ?? 0, c: document.body.className})";
    const state = await until(
      async () => {
        const s = await this.eval(probe);
        return s && (s.n > 0 || /sb-show-(errordisplay|nopreview)/.test(s.c)) ? s : null;
      },
      8000,
      150,
    );
    await sleep(300);
    return state || { n: 0, c: "timeout" };
  }

  /** Uncaught page errors since the last open. */
  async errors() {
    return (await this.cmd("errors")).out;
  }

  async screenshot(file) {
    return (await this.cmd("screenshot", file)).code === 0;
  }

  async close() {
    await this.cmd("close");
  }
}
