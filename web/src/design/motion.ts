// The motions of a slip that comes and goes on a passive page (the HUD, the notes): laid down when it arrives, picked
// up when it leaves (docs/ui-style.md "Motion"). Both are Svelte transitions played once as CSS animations that end
// completely; nothing is left running. Durations and the curve are the tokens of design/tokens.css.
import type { TransitionConfig } from "svelte/transition";

let tokens: { lay: number; hide: number; reduced: boolean } | null = null;
function read() {
  if (tokens) return tokens;
  const css = getComputedStyle(document.documentElement);
  const ms = (name: string, fallback: number) => parseFloat(css.getPropertyValue(name)) || fallback;
  tokens = { lay: ms("--motion-lay", 120), hide: ms("--motion-hide", 110), reduced: !!window.matchMedia?.("(prefers-reduced-motion: reduce)").matches };
  return tokens;
}

// --ease-lay, cubic-bezier(0.2, 0.8, 0.3, 1): fast at first, coming to rest softly
function bezier(x1: number, y1: number, x2: number, y2: number) {
  const at = (a: number, b: number, t: number) => 3 * a * t * (1 - t) ** 2 + 3 * b * t * t * (1 - t) + t ** 3;
  return (x: number) => {
    let lo = 0, hi = 1, t = x;
    for (let i = 0; i < 20; i++) {
      t = (lo + hi) / 2;
      if (at(x1, x2, t) < x) lo = t;
      else hi = t;
    }
    return at(y1, y2, t);
  };
}
const easeLay = bezier(0.2, 0.8, 0.3, 1);

/** Arriving: held a little above the page (3 % larger, turned half a degree) and laid flat. */
export function lay(_node: Element): TransitionConfig {
  const { lay, reduced } = read();
  if (reduced) return { duration: 0 };
  return { duration: lay, easing: easeLay, css: (t, u) => `opacity: ${Math.min(1, t * 3)}; transform: scale(${1 + 0.03 * u}) rotate(${0.5 * u}deg)` };
}

/** Leaving: picked up toward the eye (grows 1.5 %) while it fades. */
export function lift(_node: Element): TransitionConfig {
  const { hide, reduced } = read();
  if (reduced) return { duration: 0 };
  return { duration: hide, css: (t, u) => `opacity: ${t}; transform: scale(${1 + 0.015 * u})` };
}

// ---------------------------------------------------------------------------------------------------------------------
// The passive pages (the HUD strip, the notes band): slower than the inventory's, and the slips around a slip make
// room for it or close the gap it leaves instead of jumping (docs/ui-style.md "Motion", passive pages).

let hud: { inMs: number; outMs: number; moveMs: number; fillMs: number; ease: (x: number) => number } | null = null;
function readHud() {
  if (hud) return hud;
  const css = getComputedStyle(document.documentElement);
  const ms = (name: string, fallback: number) => parseFloat(css.getPropertyValue(name)) || fallback;
  hud = { inMs: ms("--motion-hud-in", 260), outMs: ms("--motion-hud-out", 200), moveMs: ms("--motion-hud-move", 240), fillMs: ms("--motion-hud-fill", 300), ease: easeHud };
  return hud;
}

// --ease-hud, cubic-bezier(0.22, 1, 0.36, 1)
export const easeHud = bezier(0.22, 1, 0.36, 1);

/** How long a meter takes to fill or empty, ms (0 with reduced motion). */
export function fillMs(): number {
  return read().reduced ? 0 : readHud().fillMs;
}

/** The room a row takes in its column: its height, and the flex gap that lies on one side of it. A row with a row
 * before it owns the gap above it; the first of several owns the one below it; one alone owns none. */
function room(node: Element) {
  const el = node as HTMLElement;
  const gap = el.parentElement ? parseFloat(getComputedStyle(el.parentElement).rowGap) || 0 : 0;
  const side = el.previousElementSibling ? "marginTop" : el.nextElementSibling ? "marginBottom" : "";
  return { height: el.offsetHeight, gap, side };
}
const space = (r: { height: number; gap: number; side: string }, t: number, u: number) =>
  `height: ${(r.height * t).toFixed(2)}px; ${r.side === "marginTop" ? "margin-top" : "margin-bottom"}: ${(-r.gap * u).toFixed(2)}px;`;

/** Arriving: laid down (a little above the page, a little turned) while the room opens for it. */
export function arrive(node: Element): TransitionConfig {
  const { reduced } = read();
  if (reduced) return { duration: 100, css: (t) => `opacity: ${t}` };
  const { inMs, ease } = readHud();
  const r = room(node);
  return {
    duration: inMs,
    easing: ease,
    css: (t, u) => `${r.side ? space(r, t, u) : ""} opacity: ${Math.min(1, t * 2.5)}; transform: scale(${1 + 0.03 * u}) rotate(${0.5 * u}deg);`,
  };
}

/** Leaving: picked up toward the eye as it fades while the room closes under it. */
export function leave(node: Element): TransitionConfig {
  const { reduced } = read();
  if (reduced) return { duration: 100, css: (t) => `opacity: ${t}` };
  const { outMs, ease } = readHud();
  const r = room(node);
  return {
    duration: outMs,
    easing: ease,
    css: (t, u) => `${r.side ? space(r, t, u) : ""} opacity: ${t * t}; transform: scale(${1 + 0.02 * u});`,
  };
}

/** A thing swapped for another in the same place (the held item's label): fades and settles without moving anything. */
export function settle(_node: Element): TransitionConfig {
  const { reduced } = read();
  if (reduced) return { duration: 100, css: (t) => `opacity: ${t}` };
  const { inMs, ease } = readHud();
  return { duration: inMs, easing: ease, css: (t, u) => `opacity: ${Math.min(1, t * 2)}; transform: translateY(${(0.25 * u).toFixed(3)}rem)` };
}

/** A rubber stamp pressed down: larger and fainter at first, then thumped onto the page. */
export function press(node: Element): TransitionConfig {
  const { reduced } = read();
  if (reduced) return { duration: 100, css: (t) => `opacity: ${t}` };
  const { inMs, ease } = readHud();
  const r = room(node);
  return {
    duration: inMs,
    easing: ease,
    css: (t, u) => `${r.side ? space(r, t, u) : ""} opacity: ${Math.min(1, t * 3)}; transform: scale(${1 + 0.14 * u});`,
  };
}

/** For `animate:` on a keyed row: a row that changes place glides there. */
export function glide(node: Element, { from, to }: { from: DOMRect; to: DOMRect }) {
  const { reduced } = read();
  const dx = from.left - to.left, dy = from.top - to.top;
  if (reduced || (!dx && !dy)) return { duration: 0 };
  const { moveMs, ease } = readHud();
  return { duration: moveMs, easing: ease, css: (_t: number, u: number) => `transform: translate(${(dx * u).toFixed(2)}px, ${(dy * u).toFixed(2)}px)` };
}
