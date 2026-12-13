// Draws the dashboard into the page's one canvas. MTA copies the whole browser texture on every repaint and its browser
// rasterises in software, so:
//   - the still parts are drawn once into three cached layers (kit/stage.ts: base, lit, over), keyed by everything
//     they depend on; a frame is base + lit at alpha glow + the live parts + over;
//   - nothing is drawn unless something changed: a requestAnimationFrame loop runs only while a smoothed channel is
//     still moving (or a spark flies, or a running engine shakes hotwired wires) and stops when the picture settles;
//   - the continuous channels (needles, key angle, attitude, heading, wire sway) follow their latest value from Lua
//     with a short critically damped follow, so views sent at 30 Hz draw smoothly; booleans, lamps and glow apply
//     at once, so a flicker flickers.
import { designFor } from "./designs";
import { onArt, blank } from "./kit/assets";
import type { Frame } from "./kit/frame";
import { createKit, type Design } from "./kit";
import { Stage, type Env } from "./kit/stage";
import type { DashLayout, DashView, DesignName } from "./types";

const FOLLOW_S = 0.045; // the follow's smoothing time
const SPARK_LEAD_MS = 45; // how far past the last view the page lets a spark run on by itself
const BUZZ_MS = 40; // a running engine shaking hotwired wires is drawn at most this often

type Channel = { x: number; v: number; t: number; eps: number };
const channel = (eps: number): Channel => ({ x: 0, v: 0, t: 0, eps });

/** One step of a critically damped follow of c towards c.t over dt seconds; true while it still moves. */
function follow(c: Channel, dt: number) {
  if (c.x === c.t && c.v === 0) return false;
  const omega = 2 / FOLLOW_S;
  const k = omega * dt;
  const e = 1 / (1 + k + 0.48 * k * k + 0.235 * k * k * k);
  const change = c.x - c.t;
  const temp = (c.v + omega * change) * dt;
  c.v = (c.v - omega * temp) * e;
  c.x = c.t + (change + temp) * e;
  if (Math.abs(c.x - c.t) < c.eps && Math.abs(c.v) < c.eps * 10) {
    c.x = c.t;
    c.v = 0;
    return false;
  }
  return true;
}

export type RendererHost = {
  layout: (l: DashLayout) => void; // the page's layout action (sent only when it changed)
  fault: (e: unknown) => void; // an error, for the game log (the host reports the first)
};

export function createRenderer(canvas: HTMLCanvasElement, host: RendererHost) {
  const ctx = canvas.getContext("2d")!;
  let view: DashView | null = null;
  let viewAt = 0;
  let vehicle: number | null = null;
  let fresh = true;
  let stage: Stage | null = null;
  let envKey = "";
  let design: Design | null = null;
  let designName: DesignName | null = null;
  const broken = new Set<DesignName>();
  let layers: { key: string; base: HTMLCanvasElement; lit: HTMLCanvasElement; over: HTMLCanvasElement } | null = null;
  let art = 0; // bumped when a picture arrives: the layers are drawn again
  let laid = "";
  let raf = 0;
  let timer = 0;
  let last = 0;
  let lastDrawn = 0;
  let frames = 0;
  let headingUnwrapped = 0;

  const ch = {
    speed: channel(0.02),
    rpm: channel(0.0002),
    fuel: channel(0.0002),
    volts: channel(0.0002),
    heat: channel(0.0002),
    key: channel(0.02),
    pitch: channel(0.02),
    roll: channel(0.02),
    heading: channel(0.02),
    altitude: channel(0.5),
    climb: channel(2),
    rotor: channel(0.0005),
    join: channel(0.001),
    sway0: channel(0.002),
    sway1: channel(0.002),
  };

  onArt(() => {
    art++;
    if (stage) stage.parts.clear();
    schedule();
  });

  function targets(v: DashView) {
    ch.speed.t = v.speed;
    ch.rpm.t = v.rpm;
    ch.fuel.t = v.fuel;
    ch.volts.t = v.volts;
    ch.heat.t = v.heat ?? 0;
    ch.key.t = v.key.angle;
    ch.pitch.t = v.pitch;
    ch.roll.t = v.roll;
    // the heading turns the short way round: follow an unwrapped value
    let d = v.heading - (((headingUnwrapped % 360) + 360) % 360);
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    headingUnwrapped += d;
    ch.heading.t = headingUnwrapped;
    ch.altitude.t = v.altitude;
    ch.climb.t = v.climb;
    ch.rotor.t = v.rotor;
    ch.join.t = v.ign.join;
    ch.sway0.t = v.ign.sway[0];
    ch.sway1.t = v.ign.sway[1];
  }

  function snap() {
    for (const c of Object.values(ch)) {
      c.x = c.t;
      c.v = 0;
    }
  }

  /** The page's place and size as the kit sees it. */
  function env(v: DashView): Env {
    const dpr = window.devicePixelRatio || 1;
    return { px: v.px, half: v.half, x0: v.x0, y0: v.y0, dpr, width: window.innerWidth, height: window.innerHeight };
  }

  /** Builds the stage and the design again when the place, the size or the design changed. */
  function prepare(v: DashView) {
    const e = env(v);
    let want = designFor(v.design);
    if (broken.has(want.name)) want = designFor("standard");
    const key = `${e.px}|${e.half}|${e.x0}|${e.y0}|${e.dpr}|${e.width}|${e.height}`;
    if (key !== envKey || !stage) {
      envKey = key;
      const w = Math.max(1, Math.round(e.width * e.dpr));
      const h = Math.max(1, Math.round(e.height * e.dpr));
      if (canvas.width !== w || canvas.height !== h) {
        canvas.width = w;
        canvas.height = h;
      }
      stage = new Stage(e);
      design = null;
      layers = null;
    }
    if (!design || designName !== want.name) {
      designName = want.name;
      design = want.factory(createKit(stage));
      layers = null;
    }
    return stage;
  }

  function frameOf(v: DashView, now: number, dt: number): Frame {
    const sparkLead = Math.min(SPARK_LEAD_MS, now - viewAt);
    return {
      view: v,
      powered: v.powered,
      glow: v.glow,
      bulb: v.bulb,
      slow: v.slow,
      fast: v.fast,
      kmh: v.kmh,
      speedTop: v.speedTop,
      topKmh: v.topKmh,
      gear: v.gear,
      cranking: v.cranking,
      rpmShare: ch.rpm.x,
      shown: { speed: ch.speed.x, fuel: ch.fuel.x, volts: ch.volts.x, heat: ch.heat.x },
      s: {
        engine: v.engine,
        lights: v.lights,
        locked: v.locked,
        handbrake: v.handbrake,
        throttle: v.throttle,
        brake: v.brake,
        pitch: ch.pitch.x,
        roll: ch.roll.x,
        heading: ((ch.heading.x % 360) + 360) % 360,
        altitude: ch.altitude.x,
        climb: ch.climb.x,
        rotor: ch.rotor.x,
        gearDown: v.gearDown,
        heat: v.heat === null ? null : ch.heat.x,
      },
      lamps: v.lamps,
      keyPos: v.key.pos,
      keyAngle: ch.key.x,
      ign: {
        ...v.ign,
        join: ch.join.x,
        sway: [ch.sway0.x, ch.sway1.x],
        spark: v.ign.spark === null ? null : v.ign.spark + Math.max(0, sparkLead),
        now,
      },
      radio: v.radio,
      heatLamp: v.heatLamp,
      now,
      dt,
      fresh,
    };
  }

  /** Draws the three cached layers for frame f. */
  function build(st: Stage, f: Frame) {
    const w = canvas.width;
    const h = canvas.height;
    const make = (pass: "base" | "lit" | "over") => {
      const c = blank(w, h);
      st.ctx = c.getContext("2d")!;
      st.pass = pass;
      st.glow = 1;
      design!.draw(f);
      st.ctx.setTransform(1, 0, 0, 1, 0, 0);
      return c;
    };
    st.radioBox = null;
    const base = make("base");
    const crisp = make("lit");
    const over = make("over");
    // the bloom of the lit print: two blurs of it added under the crisp print
    const lit = blank(w, h);
    const g = lit.getContext("2d")!;
    const S = st.env.px * st.env.dpr * 1.45;
    g.filter = `blur(${(0.7 * S).toFixed(2)}px)`;
    g.globalCompositeOperation = "lighter";
    g.globalAlpha = 0.9;
    g.drawImage(crisp, 0, 0);
    g.filter = `blur(${(2.2 * S).toFixed(2)}px)`;
    g.globalAlpha = 0.55;
    g.drawImage(crisp, 0, 0);
    g.filter = "none";
    g.globalAlpha = 1;
    g.globalCompositeOperation = "source-over";
    g.drawImage(crisp, 0, 0);
    return { base, lit, over };
  }

  function draw(now: number, dt: number) {
    const v = view;
    if (!v) return;
    const st = prepare(v);
    const f = frameOf(v, now, dt);
    st.now = now;
    st.view = v;
    const key = `${v.design}|${designName}|${envKey}|${v.speedTop}|${v.topKmh}|${v.heat !== null}|${v.radio.kind}|${art}`;
    try {
      if (!layers || layers.key !== key) {
        layers = { key, ...build(st, f) };
        const r = st.radioBox as DashLayout["radio"] | null;
        const out: DashLayout = { design: v.design, top: Math.round(design!.top * 100) / 100 };
        if (r) out.radio = r;
        const json = JSON.stringify(out);
        if (json !== laid) {
          laid = json;
          host.layout(out);
        }
      }
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.globalAlpha = 1;
      ctx.globalCompositeOperation = "source-over";
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      ctx.drawImage(layers.base, 0, 0);
      if (f.glow > 0) {
        ctx.globalAlpha = f.glow;
        ctx.drawImage(layers.lit, 0, 0);
        ctx.globalAlpha = 1;
      }
      st.ctx = ctx;
      st.pass = "live";
      st.glow = f.glow;
      st.again = false;
      design!.draw(f);
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.globalAlpha = 1;
      ctx.globalCompositeOperation = "source-over";
      ctx.drawImage(layers.over, 0, 0);
      frames++;
      lastDrawn = now;
      fresh = false;
    } catch (e) {
      host.fault(e);
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      st.inLive = st.inOver = false;
      if (designName && designName !== "standard") {
        broken.add(designName); // that design fails: the standard one stands in until the page reloads
        design = null;
        layers = null;
        schedule();
      }
    }
  }

  function step(dt: number) {
    let moving = false;
    for (const c of Object.values(ch)) if (follow(c, dt)) moving = true;
    return moving;
  }

  /** What keeps moving with no new view: a spark running on, a running engine shaking the wires. */
  function animating(now: number): "fast" | "slow" | false {
    const v = view;
    if (!v) return false;
    if (v.ign.spark !== null && now - viewAt < SPARK_LEAD_MS) return "fast";
    if (v.ign.look === "wires" && v.ign.buzz && v.powered) return "slow";
    return false;
  }

  function tick(t: number) {
    raf = 0;
    const dt = last ? Math.min(100, t - last) : 0;
    last = t;
    const moving = step(dt / 1000);
    draw(t, dt);
    const more = animating(t);
    if (moving || more === "fast" || stage?.again) schedule();
    else if (more === "slow") {
      last = 0;
      timer = window.setTimeout(() => {
        timer = 0;
        schedule();
      }, BUZZ_MS);
    } else last = 0;
  }

  function schedule() {
    if (!raf) raf = requestAnimationFrame(tick);
  }

  return {
    /** A new view from Lua (already tidied). */
    view(v: DashView) {
      if (v.vehicle !== vehicle) {
        vehicle = v.vehicle;
        fresh = true;
        headingUnwrapped = v.heading;
        targets(v);
        snap(); // a new vehicle: the needles start where Lua has them (Lua brings them up from rest itself)
      } else targets(v);
      view = v;
      viewAt = performance.now();
      if (timer) {
        clearTimeout(timer);
        timer = 0;
      }
      schedule();
    },
    /** The page changed size: draw again at the new size. */
    resize() {
      envKey = "";
      schedule();
    },
    get frames() {
      return frames;
    },
    get lastDrawn() {
      return lastDrawn;
    },
  };
}
