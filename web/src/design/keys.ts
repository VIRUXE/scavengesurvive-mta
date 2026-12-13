// How a key is shown (docs/ui-style.md "Keycap"): Lua sends MTA's key names, upper-cased ("F", "LCTRL", "NUM+",
// "MOUSE1", "ARROW_U"), and texts carry them in brackets ("Hold [F] to ..."). keyFace turns a name into what its cap
// shows, splitKeys cuts a text into words and caps. Only names on the list below become caps, so "[EBS]" or
// "[old pass]" stay words.

export type MousePart = "left" | "right" | "middle" | "wheel-up" | "wheel-down";
export type KeyFace = { text: string; wide: boolean } | { mouse: MousePart };

const WORDS: Record<string, string> = {
  LCTRL: "Ctrl", RCTRL: "Ctrl", CTRL: "Ctrl",
  LALT: "Alt", RALT: "Alt", ALT: "Alt",
  LSHIFT: "Shift", RSHIFT: "Shift", SHIFT: "Shift",
  SPACE: "Space", TAB: "Tab", ENTER: "Enter", RETURN: "Enter", ESCAPE: "Esc", ESC: "Esc",
  BACKSPACE: "Backspace", CAPSLOCK: "Caps", PGUP: "PgUp", PGDN: "PgDn",
  HOME: "Home", END: "End", INSERT: "Ins", DELETE: "Del", PAUSE: "Pause",
  ARROW_U: "↑", ARROW_D: "↓", ARROW_L: "←", ARROW_R: "→",
};
const NUM: Record<string, string> = { ADD: "+", SUB: "-", MUL: "*", DIV: "/", DEC: ".", ENTER: "Enter" };
const MOUSE: Record<string, MousePart> = {
  MOUSE1: "left", MOUSE2: "right", MOUSE3: "middle", MOUSE_WHEEL_UP: "wheel-up", MOUSE_WHEEL_DOWN: "wheel-down",
};

/** What the cap of a key name shows, or null when the name is not a key this list knows. */
function known(raw: string): KeyFace | null {
  const k = raw.trim().toUpperCase();
  if (MOUSE[k]) return { mouse: MOUSE[k] };
  if (/^[A-Z0-9]$/.test(k)) return { text: k, wide: false };
  if (/^F([1-9]|1[0-2])$/.test(k)) return { text: k, wide: false };
  if (WORDS[k]) return { text: WORDS[k], wide: k === "SPACE" };
  // the keypad: "NUM+", "NUM_ADD", "NUM_5", "NUM5"
  const num = /^NUM_?(.+)$/.exec(k);
  if (num) {
    const rest = NUM[num[1]] ?? (/^[0-9+\-*/.]$/.test(num[1]) ? num[1] : null);
    if (rest) return { text: `Num ${rest}`, wide: false };
  }
  return null;
}

/** The cap for a key name; a name the list does not know is shown as it came. */
export function keyFace(raw: string): KeyFace {
  return known(raw) ?? { text: raw, wide: raw.length > 3 };
}

export type KeyPart = { key: string } | { text: string };

/** A text cut into words and keys: "Hold [F] to cast" -> "Hold ", F, " to cast". */
export function splitKeys(text: string): KeyPart[] {
  const out: KeyPart[] = [];
  let at = 0;
  for (const m of text.matchAll(/\[([^\[\]\n]{1,16})\]/g)) {
    if (!known(m[1])) continue;
    if (m.index > at) out.push({ text: text.slice(at, m.index) });
    out.push({ key: m[1] });
    at = m.index + m[0].length;
  }
  if (at < text.length) out.push({ text: text.slice(at) });
  return out;
}
