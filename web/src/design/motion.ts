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
