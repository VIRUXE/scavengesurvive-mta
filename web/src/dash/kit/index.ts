// The dashboard kit: everything a design needs to draw a vehicle's instrument cluster as a physical object. It mirrors
// the dx kit of hud/client/dashboard.lua (same part names, same design units, same layout and radioFit maths), so a
// dx design in hud/client/dashboards/<name>.lua ports almost line by line into web/src/dash/designs/<name>.ts.
//
// ## A design
//
//   import type { DesignFactory } from "../kit";
//   const sports: DesignFactory = (kit) => {
//     const { logic, P, ink, rgba } = kit;
//     const K = 1.45, BOTTOM = 474;
//     const X = 214, Y = 420, W = 212, H = 54;
//     const FIT = kit.radioFit(X - 20, X + W + 1, K);
//     const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "black", material: "carbon" });
//     function draw(f: Frame) { ... L.bezel(...); L.needleAt(...); ... }
//     return { top: BOTTOM - H * FIT.K, draw };
//   };
//   export default sports;
//
// Register it in designs/index.ts. A design is built again whenever the page's size or place changes (kit.layout and
// kit.radioFit read them), so keep per-vehicle state (a design's own eased needle) in the closure and reset it on
// f.fresh, as the dx designs do.
//
// ## Porting a dx design
//
//   - `local a, b = L.polar(...)` becomes `const [a, b] = L.polar(...)` (L.at likewise).
//   - Colours: `P.X` stays (palette.ts holds every colour as an Rgb). Where Lua passed a tocolor() to a part, pass a
//     CSS string: css(P.X) / rgba(P.X, 255) for the object's own paint, or an Ink for backlit print: ink(f.glow) and
//     ink(f.glow, logic.RED) keep their dx spelling and become print that is dull grey unlit and glows when lit.
//     printed(rgb) is print the light does not come through (dark print on an ivory face, a legend painted on a
//     plate): the same in every pass, so the face's backlight glows round it.
//   - `logic.lit("fast", f.now)` is f.fast and `logic.lit("slow", f.now)` is f.slow (Lua sends the phase).
//   - `f.s.engine`, `f.s.heading` ... are there; getPedControlState(..., "accelerate" / "brake_reverse") is
//     f.s.throttle / f.s.brake. f.shown, f.rpmShare, f.kmh, f.gear, f.speedTop, f.topKmh, f.cranking, f.dt and f.fresh
//     mean what they meant (frame.ts).
//   - Wrap whatever reads a moving value in L.live(() => ...): the LCD's digits, a lamp the design lights itself, a
//     needle the design draws by hand. Everything outside L.live is drawn once into the cached layers (see below) and
//     must not depend on the moving parts of f. The kit's own parts already split themselves.
//   - The dx hood (discs and rects in HOOD colours) becomes L.housing(L.stadium(...) or L.roundRect(...), { material }).
//
// ## The passes (what goes where)
//
// The renderer runs draw(f) once for each cached layer whenever the size, the design, speedTop, topKmh, the weapon
// (armed or not) or the radio kind change, and then once per frame for the live pass only:
//
//   base  the unlit object: housings, wells, bezels, faces, the lens of the tell-tales, unlit print.
//   lit   the lit print and the backlight in the faces; bloom is baked over the whole layer afterwards. Drawn over
//         base with globalAlpha = glow, so glow fades print from dull grey to warm white and a flicker flickers.
//   over  laid over the needles: hub caps and glass (L.over).
//   live  every frame: needles, lit lamps, LCD digits, the ignition's key and wires, the radio's display (L.live).
//
// A part drawn outside L.live / L.over draws in base and lit by its paint: a CSS string is the object (base only), an
// Ink is print (unlit in base, lit in lit). Inside L.live a CSS string draws as given and an Ink at the glow now.
// The frame is then: base, lit at alpha glow, live, over: a handful of drawImage calls and the moving parts. Nothing
// in the live pass may use shadowBlur or filter; parts that glow (needles, lamps, digits, sparks) use sprites the kit
// renders once (Stage.part) and keeps until the size changes.
//
// ## The parts (L = kit.layout(K, bottom, base, shift?, style?))
//
// Geometry and print (design units, the dx ones; deg clockwise from straight up; frac 0..1 along +-sweep):
//   text(s, x, y, paint, ly, font=1)        centred; font 1 numerals, 2 spaced capitals (legends stay as dx prints them)
//   rect, stroke(x1,y1,x2,y2,paint,w,cap?), disc, frame(x,y,w,h,paint,t)
//   at(cx,cy,deg,r) / polar(cx,cy,sweep,frac,r) -> [x, y]
//   tick(cx,cy,sweep,frac,r1,r2,paint,w), arc(cx,cy,sweep,f1,f2,r,paint,w), scale(cx,cy,r,sweep,top,major,minors,paint,ly,div?)
//   segments(cx,cy,r,from,to,n,colourOf(i),w)   an LCD bar graph round a dial (call inside L.live when it moves)
// Dials:
//   bezel(cx,cy,r,face?,ring?,backlight?)   well + ring + face (+ backlight in lit, glass in over). face "black" |
//                                "ivory" | Rgb, ring "chrome" | "black" | Rgb (chrome anodised in that colour); defaults
//                                from style; backlight false leaves the face's light to the design
//   needleAt(cx,cy,sweep,frac,reach,tail,width,powered,rgb?)   needle(cx,cy,deg,...)   hand(cx,cy,deg,reach,tail,w,paint)
//   hub(cx,cy,r)  revs(cx,cy,r,sweep,top,major,f,col,red,ly)  small(...)  heat(...)  heatLamp(f)
//   airspeed, altimeter, climb, gyro, horizon(cx,cy,r,pitch,roll,glow,look?), tape(cx,y,w,h,heading,glow,powered)
//                                the flight instruments (./flight.ts); horizon look "civil" (blue over brown) or
//                                "military" (grey over black)
//   pointer(cx,cy,deg,reach,tail,w)  pointerAt(cx,cy,sweep,frac,reach,tail,w)   a white painted instrument pointer
//   gaugeWindow(x,y,w,h,r?)      a rectangular black-faced case under glass for small gauges sharing it
// Lamps and digits:
//   lampShows(f,key) -> [on, rgb]   telltales(f,keys,xs,y) (one smoked lens behind the row)   telltale(f,key,x,y)
//   caption(x,y,w,h,label,on,rgb,glow)   captionBlock(x,y,w,h)   lamp(x,y,r,on,rgb,glow)   lens(x,y,w,h,r?)
//   lcd(x,y,w,h,cells,text|null,rgb,f,back?)   seven segments with ghosts; "." lights the point of the cell before
//   lcdWash(shape,rgb,f)   the faint light behind an LCD's glass while powered (lcd and lcdWindow with f do it)
//   lcdWindow(x,y,w,h,back?,r?,f?)   an empty LCD window, filled by: lcdDigits(x,y,w,h,cells,text|null,rgb,f,back?),
//   lcdBars(x,y,w,h,n,litOf(i) -> Rgb|null,f,back?) (a level in bars), lcdArc(cx,cy,r,from,to,n,litOf,w,f,back?|null)
//   (segments round a dial, in a curved window of their own unless back is null; band(...) is that window's shape)
// The object:
//   housing(shape, { material, colour, tint, tile, rim, lip, lipWidth, shadow })   the drop shadow, material, lamp, bevel, lip
//   stadium(x,y,w,h) / roundRect(x,y,w,h,r) / circle(cx,cy,r) -> shape    well(shape, floor?, depth?)   insetShadow(shape)
//   panel(x,y,w,h,plate?,rim?)   screw(x,y,r?,turn?)   wellDisc(cx,cy,r)   face(...)   glass(cx,cy,r)
//   ring(cx,cy,r1,r2,look?)   a bezel's ring at any width (the rim of a chrome pod)
//   worn(shape, { seed, scuffs?, fade?, grime?, primer?, metal? })   years on a painted part, over its housing: sun
//     fade, scuffs to the primer (and the metal; metal null for plastic) along its edges, grime at its foot; seeded
//   dzus(x,y,r?,turn?)   a military panel's quarter-turn fastener   stencil(s,x,y,colour,ly)   sprayed stencil letters
//   faceLight(face,f,holes?,unlit?)   a pale face's light drawn live (shadow unlit, warm lit), round windows in it
// The rest:
//   ignition(f,cx,cy)   the whole switch (boss, dots, barrel, key | empty | forced + tool | wires + sparks)
//   radio(family,x,y,w,h,f)   family "classic" | "standard" | "sports" | "cb" | "marine" | "air" | "dispatch"
//   live(fn), over(fn), ctx() (the context in design units, for drawing by hand), toPage(x,y), pass()
//   again()   in the live pass: draw another frame (a design's own eased needle, kit.ease, still moving)
//
// ## Materials and bezels
//
// Materials (housing's material, style.material): vinyl, carbon, walnut, aluminium, olive, yellow, gelcoat, avionics,
// plastic: photographs in web/src/assets/dash/<name>.webp (384 px tiles), procedural stand-ins until they are there.
// One tile covers about 60 design units (tile), darken with tint. Bezel rings: chrome (a car), black (knurled, sporty
// or military), or an Rgb (anodised). Faces: black, ivory (a classic, a boat), or an Rgb. The sprites' geometry is in
// assets.ts (RING_BAND); a ring is remapped from the photograph's band onto the thin ring a dial draws.
import { P } from "../palette";
import { rng } from "./assets";
import type { Frame } from "./frame";
import { IGN_R, IGN_TICK_R } from "./ignition";
import { makeLayout, type Style } from "./layout";
import { logic } from "./logic";
import { blend, css, ease, ink, mix, printed, rgba, shade } from "./paint";
import type { Stage } from "./stage";

export type { Frame } from "./frame";
export type { Layout, Shape, Style } from "./layout";
export type { Paint, Ink } from "./paint";

/** What a design returns: the canvas y of its top edge (as the dx design's top) and its draw. */
export type Design = { top: number; draw: (f: Frame) => void };
export type DesignFactory = (kit: Kit) => Design;

// The radio face (FACE in dashboard.lua): right of the cluster, mirroring the ignition barrel on the left.
const FACE = { GAP: 3, W: 40, MIN: 20, H: 31, IGN_CLEAR: 117, RIGHT_CLEAR: 485 };

export function createKit(st: Stage) {
  const half = st.env.half;

  /** The dx layout: a design laid out about canvas x 320 at its natural size drawn K times that, scaled about its
   * bottom centre so its edge `base` sits at canvas y `bottom`; shift moves it right in its own units. style: the
   * defaults its parts take (ring, face, material). */
  function layout(K: number, bottom: number, base: number, shift = 0, style: Style = {}) {
    return makeLayout(st, K, bottom, base, shift, style);
  }

  /** Where a design with a radio face draws it, and at what scale (dashboard.lua radioFit): ign is the x of its
   * ignition barrel's centre and right the x of its right edge, in design units before any shift; K its natural
   * scale. Returns { K, shift, x, w, h }: the scale and shift for its layout, the face's left edge, width, height. */
  function radioFit(ign: number, right: number, K: number) {
    const leftOff = FACE.IGN_CLEAR - 640 / 2 - (half - 320);
    const rightOff = FACE.RIGHT_CLEAR - 640 / 2 + (half - 320);
    const base = right + FACE.GAP - ign;
    let w = Math.min(FACE.W, (rightOff - leftOff) / K - base);
    if (w < FACE.MIN) {
      w = FACE.MIN;
      K = (rightOff - leftOff) / (base + w);
    }
    const left = ign - (IGN_TICK_R + 3);
    const faceRight = right + FACE.GAP + w;
    const centred = 320 - (left + faceRight) / 2;
    const lo = leftOff / K - (ign - 320);
    const hi = rightOff / K - (faceRight - 320);
    return { K, shift: Math.max(lo, Math.min(hi, centred)), x: right + FACE.GAP, w, h: FACE.H };
  }

  // rng(seed): a seeded random sequence (0..1), for wear that must fall the same way every time a layer is drawn
  return { logic, P, layout, radioFit, ink, printed, rgba, css, mix, shade, blend, ease, rng, half, IGN_R, IGN_TICK_R };
}

export type Kit = ReturnType<typeof createKit>;
