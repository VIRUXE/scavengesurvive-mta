// The page's end of the bridge. Inside MTA `window.mta` exists and messages travel through it; in a desktop browser
// the mock game (./mock) answers instead, so every screen can be worked on without the game.
import type { FromPage, ToPage } from "./protocol";

declare const __GAME__: boolean; // true in the build that ships in the resource: the mock is left out
type Listener = (msg: ToPage) => void;
declare global {
  interface Window {
    mta?: { triggerEvent: (name: string, ...args: string[]) => void };
    webui: { receive: (json: string | ToPage[]) => void };
  }
}

const listeners = new Set<Listener>();
let mock: ((msg: FromPage) => void) | null = null;

export const inGame = typeof window.mta !== "undefined";

export function send(msg: FromPage) {
  if (inGame) window.mta!.triggerEvent("webuiMessageSent", JSON.stringify(msg));
  else mock?.(msg);
}

export function listen(fn: Listener) {
  listeners.add(fn);
  return () => listeners.delete(fn);
}

export function deliver(msgs: ToPage[]) {
  for (const m of msgs) for (const fn of listeners) fn(m);
}

window.webui = { receive: (json) => deliver(typeof json === "string" ? JSON.parse(json) : json) };

// the game log is the only place an error in a player's page can be seen
let reported = 0;
function report(text: string) {
  if (reported++ < 5) send({ t: "error", text: text.slice(0, 300) });
}
window.addEventListener("error", (e) => report(`${e.message} @ ${e.filename?.split("/").pop()}:${e.lineno}`));
window.addEventListener("unhandledrejection", (e) => report(`rejected: ${String(e.reason)}`));

export async function start() {
  if (!__GAME__ && !inGame) mock = (await import("./mock")).attach(deliver);
  const reducedMotion = !!window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;
  send({ t: "ready", agent: navigator.userAgent, reducedMotion });
}
