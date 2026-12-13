// What the dashboard preview's stand-in game sends: a vehicle's state set by hand (sliders, toggles, the URL) turned
// into DashViews the way hud/client/dashboard.lua builds them, every 33 ms, with the crank and stall performances
// sampled by a port of logic.sample / logic.ignitionAct (hud/shared/logic/dashboard.lua). Nothing here ships, and
// nothing here is a rule the page follows: in the game all of it is Lua's.
import type { DashView, DesignName, LampKey, Rgb } from "./types";

export const Y_TOP = 380; // canvas y of the page's top edge (Lua's rect)

export type Look = "key" | "empty" | "wires" | "forced";
export type CrankCode = "OK" | "ACC" | "BATTERY_FLAT" | "STARTER_BAD" | "DAMAGED" | "NO_FUEL" | "NO_KEY" | "SPARK" | "NO_BATTERY";

export type MockState = {
  design: DesignName;
  screenW: number;
  screenH: number;
  speed: number; // km/h
  rpm: number; // share of MAX_RPM while the engine runs
  fuel: number; // share
  volts: number | null; // share of 8..16 V; null: what the battery and the alternator give
  glow: number | null; // null: from power and engine
  powered: boolean; // the key in ACC (the engine running powers the panel too)
  engine: boolean;
  lights: boolean;
  locked: boolean;
  handbrake: boolean;
  lamps: Partial<Record<LampKey, boolean>>; // forced on
  bulb: boolean; // hold the bulb check
  pitch: number;
  roll: number;
  heading: number;
  altitude: number;
  climb: number;
  rotor: number;
  gearDown: boolean;
  gear: number;
  throttle: boolean;
  brake: boolean;
  armed: boolean;
  heat: number;
  radioKind: string;
  radioOn: boolean;
  freq: number | null;
  quality: number | null;
  tx: boolean;
  ign: Look;
  keyPos: "off" | "acc" | "start" | null; // null: from the state
  tool: "screwdriver" | "pick" | null;
  spark: number | null; // hold a spark at this many ms (a still for screenshots)
  join: number | null; // hold the wire ends at this join
  sway: number; // a sideways acceleration in m/s2 held on the wires
  topKmh: number;
  vehicle: number;
};

export function defaults(): MockState {
  return {
    design: "standard", screenW: 1920, screenH: 1080,
    speed: 0, rpm: 0.2, fuel: 0.62, volts: null, glow: null,
    powered: false, engine: false, lights: false, locked: false, handbrake: false, lamps: {}, bulb: false,
    pitch: 0, roll: 0, heading: 0, altitude: 0, climb: 0, rotor: 0, gearDown: true, gear: 1, throttle: false, brake: false,
    armed: false, heat: 0,
    radioKind: "car", radioOn: false, freq: 98.2, quality: 0.75, tx: false,
    ign: "key", keyPos: null, tool: null, spark: null, join: null, sway: 0,
    topKmh: 160, vehicle: 1,
  };
}

// ---------------------------------------------------------------------------------------------- the dx rules, ported

const RED: Rgb = [0xff, 0x22, 0x22];
const AMBER: Rgb = [0xff, 0xa8, 0x00];
const GREEN: Rgb = [0x33, 0xff, 0x33];
const LAMP_RGB: Record<LampKey, Rgb> = { bat: RED, chk: AMBER, lgt: GREEN, dor: GREEN, hbk: RED, fuel: AMBER };
const IDLE_RPM = 800;
const MAX_RPM = 7000;
const FLASH_MS = 4000;
const STALL_MS = 1500;
const KEY_ANGLES = { off: -45, acc: 0, start: 45 };
const KEY_DEG_PER_S = 700;
const TWIST_MS = 320;
const SPARK_MS = 170;
const JIGGLE_MS = 450;
const SPARK_HOLD_MS = 230;
const SPRING_MS = 600;
const TOOL_OUT_MS = 250;
const JIGGLE_DEG = 7;

type Spec = { bulb?: number; crank?: string; ms: number; sound?: string; flicker?: boolean; steady?: LampKey; flash?: LampKey };
const CRANKS: Record<CrankCode, Spec> = {
  OK: { bulb: 700, crank: "catch", ms: 1400 },
  ACC: { bulb: 700, ms: 700 },
  NO_BATTERY: { ms: 0 },
  BATTERY_FLAT: { crank: "click", ms: 1300, flicker: true },
  STARTER_BAD: { bulb: 700, crank: "dead", ms: 1300 },
  DAMAGED: { bulb: 700, crank: "grind", ms: 2200, steady: "chk" },
  NO_FUEL: { bulb: 700, crank: "steady", ms: 2200, steady: "fuel" },
  NO_KEY: { ms: 500 },
  SPARK: { bulb: 400, crank: "click", ms: 700, flicker: true },
};
const STALLS: Record<string, LampKey> = { NO_FUEL: "fuel", DAMAGED: "chk", STALL: "chk", BATTERY_FLAT: "chk", NO_BATTERY: "chk" };

type Perf = { kind: "crank" | "stall"; code: string; how: string | null; start: number; lead: number };
type Shot = { rpm?: number; volts?: number; glow?: number; bulb?: boolean; flash?: LampKey; solid?: Partial<Record<LampKey, boolean>>; start?: boolean };

const lit = (mode: string, now: number) => (mode === "on" ? true : mode === "slow" ? Math.floor(now / 500) % 2 === 0 : mode === "fast" ? Math.floor(now / 125) % 2 === 0 : false);

function sample(p: Perf, elapsed: number, rng: () => number): Shot | null {
  if (p.kind === "stall") {
    if (elapsed > FLASH_MS) return null;
    const out: Shot = { flash: STALLS[p.code] ?? "chk" };
    if (elapsed < STALL_MS) out.solid = { chk: p.code !== "NO_FUEL" || undefined };
    return out;
  }
  const spec = CRANKS[p.code as CrankCode] ?? CRANKS.OK;
  const total = spec.ms + (spec.flash || spec.steady ? FLASH_MS : 0);
  if (elapsed > total) return null;
  const out: Shot = { bulb: spec.bulb ? elapsed < spec.bulb : false };
  if (elapsed >= spec.ms) {
    out.flash = spec.flash;
    out.solid = spec.steady ? { [spec.steady]: true } : undefined;
    return out;
  }
  out.start = spec.crank !== undefined;
  const t = elapsed;
  if (spec.crank === "catch") {
    if (t < 600) {
      out.rpm = 220 + 60 * Math.sin(t / 45);
      out.volts = 10.4 + 0.3 * rng();
    } else if (t < 900) out.rpm = (1600 * (t - 600)) / 300 + 250;
    else out.rpm = 1850 - ((1850 - IDLE_RPM) * (t - 900)) / 500;
  } else if (spec.crank === "click") {
    const click = t % 220 < 60;
    out.rpm = click ? 30 + 30 * rng() : 0;
    out.volts = (click ? 6.2 : 8.4) + 0.6 * rng();
  } else if (spec.crank === "dead") {
    const click = t % 220 < 60;
    out.rpm = click ? 30 + 30 * rng() : 0;
    out.volts = (click ? 10.8 : 11.8) + 0.3 * rng();
  } else if (spec.crank === "grind") {
    const bind = Math.floor(t / 170) % 3 === 0;
    out.rpm = bind ? 40 + 60 * rng() : 180 + 160 * rng();
    out.volts = 9.6 + 0.8 * rng();
  } else if (spec.crank === "steady") {
    out.rpm = 240 + 45 * Math.sin(t / 70);
    out.volts = 10.2 + 0.2 * Math.sin(t / 70);
  }
  if (spec.flicker) out.glow = 0.15 + 0.35 * rng();
  return out;
}

type Act = { join?: number; spark?: number; flash?: number; jiggle?: number; tool?: "screwdriver" | "pick" };
function ignitionAct(how: string | null, code: string, elapsed: number): Act | null {
  const spec = CRANKS[code as CrankCode] ?? CRANKS.OK;
  if (how === "twist") {
    const sparked = code === "SPARK";
    const release = TWIST_MS + (sparked ? SPARK_HOLD_MS : spec.ms);
    if (elapsed > release + SPRING_MS) return null;
    const out: Act = {};
    if (elapsed < TWIST_MS) {
      const u = elapsed / TWIST_MS;
      out.join = u * u * (3 - 2 * u);
    } else if (elapsed < release) out.join = 1;
    else {
      const u = elapsed - release;
      out.join = Math.exp(-u / 150) * Math.cos(u / 48);
    }
    const since = elapsed - TWIST_MS;
    const long = SPARK_MS * (sparked ? 1.4 : 1);
    if (since >= 0 && since < long) {
      out.spark = since;
      out.flash = 1 - since / long;
      if (sparked && Math.floor(since / 45) % 2 === 1) out.flash *= 0.35;
    }
    return out;
  }
  if (how === "nokey") {
    if (elapsed > JIGGLE_MS) return null;
    return { jiggle: JIGGLE_DEG * Math.sin(elapsed / 26) * (1 - elapsed / JIGGLE_MS) };
  }
  if (how === "screwdriver" || how === "pick") {
    if (elapsed > spec.ms + TOOL_OUT_MS) return null;
    return { tool: how };
  }
  return null;
}

const WIRE_COLOURS: Rgb[] = [
  [196, 36, 30], [226, 190, 40], [40, 140, 64], [44, 92, 190], [224, 220, 208], [120, 74, 40], [226, 120, 30], [64, 64, 70], [140, 70, 160],
];
function wireColours(seed: number): Rgb[] {
  let n = Math.floor(Math.abs(seed)) % 100003;
  const pool = WIRE_COLOURS.slice(1);
  const out = [WIRE_COLOURS[0]];
  while (out.length < 4) {
    n = (n * 7919 + 104729) % 100003;
    out.push(pool.splice(n % pool.length, 1)[0]);
  }
  return out;
}

function swayStep(st: { x: number; v: number }, accel: number, dtMs: number, hz: number) {
  const w = 2 * Math.PI * hz;
  const push = -Math.max(-12, Math.min(12, accel)) * 0.55 * w * w;
  let left = Math.max(0, Math.min(100, dtMs)) / 1000;
  while (left > 0) {
    const dt = Math.min(left, 0.01);
    left -= dt;
    st.v += (push - w * w * st.x - 2 * 0.22 * w * st.v) * dt;
    st.x += st.v * dt;
  }
  if (st.x > 4 || st.x < -4) {
    st.x = Math.max(-4, Math.min(4, st.x));
    st.v = 0;
  }
}

const speedScale = (maxKmh: number) => {
  const top = Math.max(120, Math.min(320, (maxKmh || 160) * 1.1));
  const step = top > 160 ? 40 : 20;
  return Math.ceil(top / step) * step;
};

/** The canvas place of the page for a screen (Lua's rect). */
export function placeFor(sw: number, sh: number) {
  const s = sh / 480;
  const half = sw / s / 2;
  const cx1 = 117 - 30 - (half - 320);
  const cx2 = 485 + 6 + (half - 320);
  const left = Math.round(sw / 2 + (cx1 - 320) * s);
  const right = Math.round(sw / 2 + (cx2 - 320) * s);
  const top = Math.round(Y_TOP * s);
  return { px: s, half, x0: 320 + (left - sw / 2) / s, y0: top / s, left, top, width: right - left, height: sh - top };
}

const r3 = (v: number) => Math.round(v * 1000) / 1000;
const r1 = (v: number) => Math.round(v * 10) / 10;

/** The stand-in game's side of the dashboard: call tick(now) every 33 ms for the view Lua would send. */
export function createMock(state: MockState) {
  let perf: Perf | null = null;
  let needle = 0; // rpm, as dashboard.lua steps it
  const shown = { speed: 0, fuel: state.fuel, volts: 0, heat: 0 };
  let keyAngle = KEY_ANGLES.off;
  let lastTick = 0;
  const sway = [{ x: 0, v: 0 }, { x: 0, v: 0 }];
  let seed = 1;
  let rngState = 12345;
  const rng = () => ((rngState = (rngState * 1103515245 + 12345) % 2147483648) / 2147483648);

  function perform(kind: "crank" | "stall", code: string, now: number) {
    const how = kind === "stall" ? null : state.ign === "wires" ? "twist" : state.ign === "forced" ? "screwdriver" : state.ign === "empty" ? "nokey" : "key";
    if (state.ign === "empty" && kind === "crank") code = "NO_KEY";
    perf = { kind, code, how, start: now, lead: how === "twist" ? TWIST_MS : 0 };
    seed = Math.floor(now) % 89;
    if (kind === "stall") state.engine = false;
    if (kind === "crank") state.powered = true;
  }

  function tick(now: number): DashView {
    const dt = lastTick ? Math.max(0, Math.min(100, now - lastTick)) : 0;
    lastTick = now;
    let shot: Shot | null = null;
    let act: Act | null = null;
    if (perf) {
      const at = now - perf.start - perf.lead;
      shot = at < 0 ? {} : sample(perf, at, rng);
      if (perf.kind === "crank") act = ignitionAct(perf.how, perf.code, now - perf.start);
      if (!shot && !act) {
        if (perf.kind === "crank" && perf.code === "OK") state.engine = true;
        perf = null;
      } else if (perf.kind === "crank" && perf.code === "OK" && at >= CRANKS.OK.ms) state.engine = true;
      if (!shot) shot = null;
    }
    const powered = state.engine || state.powered;
    let glow = powered ? (state.engine ? 1 : 0.75) : 0;
    if (shot && (shot.bulb || shot.rpm !== undefined)) glow = powered ? 1 : 0;
    if (shot && shot.glow !== undefined) glow = powered ? shot.glow : 0;
    if (state.glow !== null) glow = powered ? state.glow : 0;
    const target = state.engine ? IDLE_RPM + state.rpm * (MAX_RPM - IDLE_RPM) : 0;
    if (shot && shot.rpm !== undefined) needle = shot.rpm;
    else {
      const rate = ((target > needle ? 6000 : 9000) * dt) / 1000;
      needle = Math.abs(target - needle) <= rate ? target : needle + (target > needle ? rate : -rate);
    }
    const autoVolts = !powered ? 8 : state.engine ? 14.1 : 12.4;
    const volts = shot?.volts ?? (state.volts !== null ? 8 + state.volts * 8 : autoVolts);
    const ease = (c: number, t: number, ms: number) => c + (t - c) * Math.min(1, dt / ms);
    shown.speed = ease(shown.speed, powered ? state.speed : 0, 120);
    shown.fuel = ease(shown.fuel, powered ? state.fuel : 0, 350);
    shown.volts = ease(shown.volts, Math.max(0, Math.min(1, (volts - 8) / 8)), shot ? 60 : 250);
    shown.heat = ease(shown.heat, powered ? state.heat : 0, 180);

    const pos = state.keyPos ?? (shot?.start ? "start" : state.engine || state.powered ? "acc" : "off");
    const keyTarget = KEY_ANGLES[pos];
    const rate = (KEY_DEG_PER_S * dt) / 1000;
    keyAngle = Math.abs(keyTarget - keyAngle) <= rate ? keyTarget : keyAngle + (keyTarget > keyAngle ? rate : -rate);

    // the lamps: the vehicle's own (logic.lamps), the performance's shot laid over them
    const modes: Record<LampKey, { mode: string; rgb: Rgb }> = {
      bat: { mode: "off", rgb: RED }, chk: { mode: "off", rgb: AMBER }, lgt: { mode: state.lights ? "on" : "off", rgb: GREEN },
      dor: { mode: "on", rgb: state.locked ? RED : GREEN }, hbk: { mode: state.handbrake ? (state.speed > 3 ? "fast" : "on") : "off", rgb: RED },
      fuel: { mode: state.fuel <= 0.15 ? "on" : "off", rgb: state.fuel <= 0.05 ? RED : AMBER },
    };
    for (const [k, on] of Object.entries(state.lamps)) if (on) modes[k as LampKey].mode = "on";
    const lamps = {} as DashView["lamps"];
    const bulb = !!shot?.bulb || state.bulb;
    for (const key of Object.keys(modes) as LampKey[]) {
      let on = lit(modes[key].mode, now);
      let rgb = key === "dor" || key === "fuel" ? modes[key].rgb : LAMP_RGB[key];
      if (bulb || shot?.solid?.[key]) on = true;
      if (shot?.flash === key) {
        on = lit("fast", now);
        rgb = RED;
      }
      lamps[key] = { on: on && powered && glow > 0, rgb };
    }
    const heatShare = state.armed ? shown.heat : null;
    for (let i = 0; i < 2; i++) swayStep(sway[i], state.sway, dt, i ? 1.95 : 1.5);
    const sparking = state.spark !== null ? state.spark : act?.spark;
    const sparkFlash = state.spark !== null ? Math.max(0, 1 - state.spark / SPARK_MS) : (act?.flash ?? 0);
    const join = state.join !== null ? state.join : (act?.join ?? 0);

    const place = placeFor(state.screenW, state.screenH);
    const view: DashView = {
      px: place.px, half: place.half, x0: place.x0, y0: place.y0,
      design: state.design,
      vehicle: state.vehicle,
      model: 411,
      speedTop: speedScale(state.topKmh),
      topKmh: state.topKmh,
      powered,
      glow: Math.round(glow * 100) / 100,
      bulb,
      slow: lit("slow", now),
      fast: lit("fast", now),
      kmh: r1(state.speed),
      speed: r1(shown.speed),
      rpm: r3(powered ? Math.max(0, Math.min(1, needle / MAX_RPM)) : 0),
      fuel: r3(shown.fuel),
      volts: r3(shown.volts),
      heat: heatShare === null ? null : r3(heatShare),
      heatLamp: powered && glow > 0 && (bulb || (state.armed && state.heat > 0.8 && lit("fast", now))),
      cranking: !!shot && shot.rpm !== undefined,
      gear: state.gear,
      lamps,
      key: { pos, angle: r1(keyAngle) },
      ign: {
        look: state.ign,
        join: r3(join),
        jiggle: r1(act?.jiggle ?? 0),
        spark: sparking === undefined || sparking === null ? null : Math.round(sparking),
        flash: r3(sparkFlash),
        tool: state.tool ?? act?.tool ?? null,
        seed: state.spark !== null ? 37 : seed,
        colours: wireColours(state.vehicle * 7 + 3),
        sway: [r3(sway[0].x), r3(sway[1].x)],
        buzz: state.engine,
      },
      radio: { kind: state.radioKind, on: state.radioOn, freq: state.freq, quality: state.quality, transmitting: state.tx },
      engine: state.engine,
      lights: state.lights,
      locked: state.locked,
      handbrake: state.handbrake,
      throttle: state.throttle,
      brake: state.brake,
      pitch: r1(state.pitch),
      roll: r1(state.roll),
      heading: r1(state.heading),
      altitude: Math.round(state.altitude),
      climb: Math.round(state.climb / 10) * 10,
      rotor: r3(state.rotor),
      gearDown: state.gearDown,
    };
    return view;
  }

  return { tick, perform, reset: () => (perf = null) };
}

/** The view as Lua's JSON writer may send it: nil fields left out, empty lists as {}, some numbers as strings. */
export function luaish(v: DashView): unknown {
  const out = JSON.parse(JSON.stringify(v)) as Record<string, unknown> & { ign: Record<string, unknown>; radio: Record<string, unknown> };
  if (v.heat === null) delete out.heat;
  if (v.ign.spark === null) delete out.ign.spark;
  if (v.ign.tool === null) delete out.ign.tool;
  if (!v.ign.colours.length) out.ign.colours = {};
  if (v.radio.freq === null) delete out.radio.freq;
  if (v.radio.quality === null) delete out.radio.quality;
  for (const k of ["bulb", "cranking", "heatLamp", "locked", "handbrake", "throttle", "brake"] as const) if (!v[k]) delete out[k];
  out.px = String(v.px);
  return out;
}
