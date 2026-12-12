// The desktop previews of the passive pages (hud.html, notes.html) show the page in an iframe sized as the game sizes
// its browser, over a stand-in world. Inside the frame the page runs as in the game: `window.mta` exists, so the
// bridge sends to the stand-in game in the parent window, which answers through `window.webui.receive` as Lua does
// with executeBrowserJavascript. Nothing here ships.
import { mount, type Component } from "svelte";

declare global {
  interface Window {
    __fromPage?: (json: string) => void; // the parent's end: what the page sent
    __stats?: () => { mutations: number; animations: number; frames: number };
  }
}

/** The unit as Lua computes it for these pages (chat/client/webchat.lua unit()): the root size over 16 px. */
export const unitFor = (w: number, h: number) => Math.max(0.82, Math.min(3, Math.min(h / 1080, w / 1700)));

/** Inside the frame: the page as the game runs it, plus counters the preview reads to see that nothing is painted
 * while nothing changes (any change to the page's DOM, any animation running, any 3D frame drawn). */
export async function runPage(load: () => Promise<{ default: Component }>, frames: () => number = () => 0) {
  window.mta = { triggerEvent: (_name: string, json: string) => window.parent.__fromPage?.(json) };
  let mutations = 0;
  new MutationObserver((list) => (mutations += list.length)).observe(document.documentElement, { subtree: true, childList: true, attributes: true, characterData: true });
  window.__stats = () => ({ mutations, animations: document.getAnimations().length, frames: frames() });
  const page = await load();
  mount(page.default, { target: document.getElementById("app")! });
}
