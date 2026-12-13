// The view as the page uses it, from whatever Lua's JSON writer sent (types.ts says what may arrive how): nothing is
// taken on trust. Missing fields get their resting value, numbers may come as strings, lists as {}.
import { logic } from "./kit/logic";
import { DESIGN_NAMES, LAMP_KEYS, type DashView, type DesignName, type LampKey, type Rgb } from "./types";

const num = (v: unknown, fallback = 0) => {
  const n = typeof v === "number" ? v : typeof v === "string" ? Number(v) : NaN;
  return Number.isFinite(n) ? n : fallback;
};
const clamp = (v: unknown, lo: number, hi: number, fallback = lo) => Math.max(lo, Math.min(hi, num(v, fallback)));
const bool = (v: unknown) => v === true || v === 1 || v === "1" || v === "true";
const obj = (v: unknown): Record<string, unknown> => (v && typeof v === "object" && !Array.isArray(v) ? (v as Record<string, unknown>) : {});
const nullable = (v: unknown, lo: number, hi: number) => (v === null || v === undefined || v === false || v === "" ? null : clamp(v, lo, hi));

function rgb(v: unknown, fallback: Rgb): Rgb {
  const a = Array.isArray(v) ? v : v && typeof v === "object" ? [obj(v)[1], obj(v)[2], obj(v)[3]] : null;
  if (!a || a.length < 3) return fallback;
  const out = [clamp(a[0], 0, 255, fallback[0]), clamp(a[1], 0, 255, fallback[1]), clamp(a[2], 0, 255, fallback[2])] as Rgb;
  return out;
}

/** A list Lua may have written as a map ({"1": ..., "2": ...}) or as {}. */
function list(v: unknown): unknown[] {
  if (Array.isArray(v)) return v;
  const o = obj(v);
  return Object.keys(o)
    .filter((k) => /^\d+$/.test(k))
    .sort((a, b) => Number(a) - Number(b))
    .map((k) => o[k]);
}

export function tidy(raw: unknown): DashView {
  const v = obj(raw);
  const design = (DESIGN_NAMES as readonly string[]).includes(v.design as string) ? (v.design as DesignName) : "standard";
  const lampsIn = obj(v.lamps);
  const lamps = {} as DashView["lamps"];
  for (const key of LAMP_KEYS as readonly LampKey[]) {
    const l = obj(lampsIn[key]);
    lamps[key] = { on: bool(l.on), rgb: rgb(l.rgb, logic.LAMP_COLOURS[key]) };
  }
  const keyIn = obj(v.key);
  const pos = keyIn.pos === "acc" || keyIn.pos === "start" ? keyIn.pos : "off";
  const ignIn = obj(v.ign);
  const look = ignIn.look === "empty" || ignIn.look === "wires" || ignIn.look === "forced" ? ignIn.look : "key";
  const sway = list(ignIn.sway);
  const radioIn = obj(v.radio);
  // the flash phases mean nothing on a dead panel: dropped there, a view that only ticks them draws nothing
  const powered = bool(v.powered);
  return {
    px: clamp(v.px, 0.2, 20, 1),
    half: clamp(v.half, 200, 2000, 320),
    x0: clamp(v.x0, -5000, 5000, 0),
    y0: clamp(v.y0, -5000, 5000, 380),
    design,
    vehicle: num(v.vehicle),
    model: num(v.model),
    speedTop: clamp(v.speedTop, 40, 1000, 160),
    topKmh: clamp(v.topKmh, 0, 2000, 0),
    powered,
    glow: clamp(v.glow, 0, 1),
    bulb: bool(v.bulb),
    slow: powered && bool(v.slow),
    fast: powered && bool(v.fast),
    kmh: clamp(v.kmh, 0, 2000),
    speed: clamp(v.speed, 0, 2000),
    rpm: clamp(v.rpm, 0, 1),
    fuel: clamp(v.fuel, 0, 1),
    volts: clamp(v.volts, 0, 1),
    heat: nullable(v.heat, 0, 1),
    heatLamp: bool(v.heatLamp),
    cranking: bool(v.cranking),
    gear: Math.round(clamp(v.gear, -1, 9)),
    lamps,
    key: { pos, angle: clamp(keyIn.angle, -180, 180, logic.KEY_ANGLES[pos]) },
    ign: {
      look,
      join: clamp(ignIn.join, -2, 1),
      jiggle: clamp(ignIn.jiggle, -45, 45),
      spark: nullable(ignIn.spark, 0, 5000),
      flash: clamp(ignIn.flash, 0, 1),
      tool: ignIn.tool === "screwdriver" || ignIn.tool === "pick" ? ignIn.tool : null,
      seed: num(ignIn.seed),
      colours: list(ignIn.colours).slice(0, 4).map((c) => rgb(c, [64, 64, 70])),
      sway: [clamp(sway[0], -10, 10, 0), clamp(sway[1], -10, 10, 0)],
      buzz: bool(ignIn.buzz),
    },
    radio: {
      kind: typeof radioIn.kind === "string" ? radioIn.kind : "",
      on: bool(radioIn.on),
      freq: nullable(radioIn.freq, 0, 10000),
      quality: nullable(radioIn.quality, 0, 1),
      transmitting: bool(radioIn.transmitting),
    },
    engine: bool(v.engine),
    lights: bool(v.lights),
    locked: bool(v.locked),
    handbrake: bool(v.handbrake),
    throttle: bool(v.throttle),
    brake: bool(v.brake),
    pitch: clamp(v.pitch, -180, 180),
    roll: clamp(v.roll, -180, 180),
    heading: ((num(v.heading) % 360) + 360) % 360,
    altitude: clamp(v.altitude, -10000, 100000),
    climb: clamp(v.climb, -100000, 100000),
    rotor: clamp(v.rotor, 0, 5),
    gearDown: bool(v.gearDown),
  };
}
