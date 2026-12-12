// The one moment of motion when the inventory opens: every surface is laid down on the bench (held a little above it,
// slightly turned, a wide shadow under it; then lying flat, its shadow tight), one after the other in reading order,
// and each thing on it settles onto it a moment later. It lasts at most about 200 ms and then ends for good: the page
// paints nothing afterwards (every painted frame is a full texture upload in MTA, docs/web-ui.md).
//
// The surfaces are DOM elements and the things are drawn by the 3D scene, so both read their pose from here for the
// same frame time: the scene calls step() and pose() inside its own requestAnimationFrame callback, which keeps every
// thing locked to its cloth while the cloth moves. The timings are tokens (design/tokens.css, --motion-lay*).

/** Where a thing is drawn now, relative to where it lies at rest: turned by r (radians, clockwise on screen) and grown by
 * s around the centre cx, cy of its surface (CSS pixels), lifted by lift (CSS pixels, as the scene's own lift). */
export type Pose = { cx: number; cy: number; s: number; r: number; lift: number };

const HELD_SCALE = 1.03; // a surface held above the bench looks this much larger from the camera above
const HELD_TURN = [-0.011, 0.012, -0.008, 0.01, -0.012, 0.009]; // radians, about 0.5 to 0.7 degrees, never the same twice in a row
const THING_LIFT = 28; // CSS pixels at 1080p: how far above its cloth a thing starts
const MAX_STEPS = 5; // surfaces after the fifth start with it
const MAX_THING_STEPS = 4;

type Cloth = { el: HTMLElement; cx: number; cy: number; delay: number; turn: number };

function token(name: string): string {
  return getComputedStyle(document.documentElement).getPropertyValue(name).trim();
}

function ms(name: string, fallback: number): number {
  const v = token(name);
  const n = parseFloat(v);
  if (!isFinite(n)) return fallback;
  return v.endsWith("ms") ? n : v.endsWith("s") ? n * 1000 : n;
}

/** A CSS cubic-bezier(x1, y1, x2, y2) as a function of progress 0..1. */
function bezier(text: string): (x: number) => number {
  const m = text.match(/cubic-bezier\(([^)]+)\)/);
  const [x1, y1, x2, y2] = m ? m[1].split(",").map(Number) : [0.2, 0.8, 0.3, 1];
  const curve = (t: number, a: number, b: number) => ((1 - 3 * b + 3 * a) * t + (3 * b - 6 * a)) * t * t + 3 * a * t;
  const slope = (t: number, a: number, b: number) => 3 * (1 - 3 * b + 3 * a) * t * t + 2 * (3 * b - 6 * a) * t + 3 * a;
  return (x) => {
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    let t = x;
    for (let i = 0; i < 8; i++) {
      const d = curve(t, x1, x2) - x;
      const s = slope(t, x1, x2);
      if (Math.abs(d) < 1e-5 || Math.abs(s) < 1e-6) break;
      t = Math.min(1, Math.max(0, t - d / s));
    }
    return curve(t, y1, y2);
  };
}

export class Arrival {
  private cloths: Cloth[] = [];
  private things = new Map<string, { cloth: Cloth; delay: number }>();
  private lay = ms("--motion-lay", 120);
  private stepMs = ms("--motion-lay-step", 12);
  private thingMs = ms("--motion-lay-thing", 4);
  private ease = bezier(token("--ease-lay"));
  private start = 0;
  private end = 0;
  private now = 0;

  constructor(private root: HTMLElement, private unit: number) {}

  /** Measures every surface at rest, then puts each in its held pose. Call before the first paint of the screen;
   * false when there is nothing to lay down. */
  begin(now = performance.now()): boolean {
    const els = [...this.root.querySelectorAll<HTMLElement>("[data-lay]")];
    els.forEach((el, i) => {
      const r = el.getBoundingClientRect(); // no transform of its own yet: the place it rests in
      const cloth: Cloth = { el, cx: r.left + r.width / 2, cy: r.top + r.height / 2, delay: Math.min(i, MAX_STEPS) * this.stepMs, turn: HELD_TURN[i % HELD_TURN.length] };
      this.cloths.push(cloth);
      el.querySelectorAll<HTMLElement>("[data-uid]").forEach((thing, k) => {
        this.things.set(thing.dataset.uid!, { cloth, delay: cloth.delay + Math.min(k, MAX_THING_STEPS) * this.thingMs });
      });
    });
    if (!this.cloths.length) return false;
    this.start = this.now = now;
    this.end = now + Math.min(els.length - 1, MAX_STEPS) * this.stepMs + MAX_THING_STEPS * this.thingMs + this.lay;
    this.apply();
    return true;
  }

  /** Runs measure with every surface where it rests (its transform off), then takes each surface's resting centre
   * again (the layout may have changed) and puts the transforms back, all in one task: nothing is painted between. */
  atRest(measure: () => void) {
    for (const c of this.cloths) c.el.style.removeProperty("transform");
    measure();
    for (const c of this.cloths) {
      const r = c.el.getBoundingClientRect();
      c.cx = r.left + r.width / 2;
      c.cy = r.top + r.height / 2;
    }
    if (this.now < this.end) this.apply();
  }

  /** Moves the surfaces to where they are at this frame time; false (and every style cleared) once all lie still. */
  step(now: number): boolean {
    this.now = now;
    if (now >= this.end) {
      this.clear();
      return false;
    }
    this.apply();
    return true;
  }

  /** How much a surface or thing is still held at this frame time: 1 held, 0 at rest. */
  private held(delay: number) {
    return 1 - this.ease((this.now - this.start - delay) / this.lay);
  }

  /** The pose of a thing at the frame time of the last step(); null for a thing that was not there at the start. */
  pose(id: string): Pose | null {
    const t = this.things.get(id);
    if (!t) return null;
    const h = this.now >= this.end ? 0 : this.held(t.cloth.delay);
    const lift = this.now >= this.end ? 0 : this.held(t.delay) * THING_LIFT * this.unit;
    return { cx: t.cloth.cx, cy: t.cloth.cy, s: 1 + (HELD_SCALE - 1) * h, r: t.cloth.turn * h, lift };
  }

  private apply() {
    for (const c of this.cloths) {
      const h = this.held(c.delay);
      c.el.style.transform = `scale(${1 + (HELD_SCALE - 1) * h}) rotate(${c.turn * h}rad)`;
      c.el.style.setProperty("--held", String(h));
    }
  }

  /** Every style this put on the surfaces taken off again: at rest the page is exactly as without the motion. */
  clear() {
    for (const c of this.cloths) {
      c.el.style.removeProperty("transform");
      c.el.style.removeProperty("--held");
    }
    this.end = this.now;
  }
}
