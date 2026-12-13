// What the kit's parts draw into: the renderer (../renderer.ts) runs a design's draw(f) once per pass, and every part
// draws only its own share of that pass (see the header of ./index.ts for the rules a design follows).
//
//   base  the unlit object: housing, wells, bezels, faces, unlit print. Cached.
//   lit   the lit print and lit faces, bloom baked in afterwards. Cached; drawn over base at globalAlpha = glow.
//   over  what lies over the needles: hub caps, glass. Cached.
//   live  everything that moves or switches: needles, lamps, digits, the key, the radio's display. Every frame.
import type { DashView } from "../types";

export type Pass = "base" | "lit" | "over" | "live";

/** Where the page is: the view's place and the canvas's device pixels. */
export type Env = {
  px: number; // screen pixels per canvas unit
  half: number; // half the screen width in canvas units
  x0: number; // canvas coordinates of the page's top left corner
  y0: number;
  dpr: number; // device pixels per CSS pixel (1 in MTA)
  width: number; // the page in CSS pixels
  height: number;
};

export class Stage {
  ctx!: CanvasRenderingContext2D;
  pass: Pass = "base";
  glow = 0; // the backlight now: how Ink draws inside live
  now = 0; // ms, the page's clock
  inLive = false;
  inOver = false;
  radioBox: { x: number; y: number; w: number; h: number } | null = null; // page pixels, set by L.radio
  again = false; // set by L.again() in a live pass: a design's own eased needle still moves, draw another frame
  view: DashView | null = null;
  // parts rendered once at device size (needles, lamps, digits): cleared whenever the size or the art changes
  readonly parts = new Map<string, HTMLCanvasElement>();
  constructor(public env: Env) {}

  /** The drawing mode of a part called now: which pass it draws for, or "skip". */
  mode(): "skip" | "base" | "lit" | "live" | "over" {
    if (this.inLive) return this.pass === "live" ? "live" : "skip";
    if (this.inOver) return this.pass === "over" ? "over" : "skip";
    return this.pass === "base" || this.pass === "lit" ? this.pass : "skip";
  }

  /** A part rendered once and kept (key must say everything it depends on except the size, which clears all). */
  part(key: string, make: () => HTMLCanvasElement): HTMLCanvasElement {
    let c = this.parts.get(key);
    if (!c) {
      if (this.parts.size > 400) this.parts.clear();
      c = make();
      this.parts.set(key, c);
    }
    return c;
  }
}
