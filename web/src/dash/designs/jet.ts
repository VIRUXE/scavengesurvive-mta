// The jet's dashboard (hud/client/dashboards/jet.lua): the plane's row of flight instruments on the dark blue-grey
// painted plate of a military panel with its lighter edge, its attitude ball a fighter's (grey sky over black ground),
// the airspeed indicator reading to 400 knots, and where a propeller aircraft shows its engine revs a thrust gauge in
// percent. On the right the fuel gauge and the thrust in one black case over an annunciator panel: ENG, FUEL, LTS,
// DOOR and a green GEAR caption while the undercarriage is down. An armed one (the Hydra: f.s.heat) has a panel one
// caption wider, grown to the left so that its right edge stays clear of the skill bars: the weapons' temperature gauge
// as a third small gauge, and a WPN OVHT caption beside GEAR, in a frame of yellow and black stripes, that flashes red
// while they overheat. The panel is a fighter's: quarter-turn fasteners, the instruments' names stencilled over them.
import type { DesignFactory, Frame, Layout } from "../kit";
import type { LampKey, Rgb } from "../types";

const jet: DesignFactory = (kit) => {
  const { logic, P } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 206;
  const Y = 426;
  const W = 228;
  const H = 48;
  const ARMED_W = 18; // the width an armed jet's panel gains: one more column of captions
  // the radio face right of the panel, the whole shifted to stay centred (kit.radioFit); the armed panel's extra
  // column pushes the face out by as much, and the fit shifts it back
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const FIT_ARMED = kit.radioFit(X - 20, X + W + ARMED_W + 1, K);
  const STYLE = { ring: "black", face: "black", material: "avionics" } as const;
  const PLAIN = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, STYLE);
  const ARMED = kit.layout(FIT_ARMED.K, BOTTOM, Y + H, FIT_ARMED.shift, STYLE);
  const R = 15;
  const CY = Y + 28;
  const PITCH = 33;
  const CX = [X + 20, X + 20 + PITCH, X + 20 + 2 * PITCH, X + 20 + 3 * PITCH, X + 20 + 4 * PITCH];
  const SIDE = X + 171;
  const KNOTS_TOP = 400;
  const ARCS: [number, number, Rgb][] = [
    [0.25, 0.7, P.GREEN],
    [0.7, 0.9, P.AMBER],
    [0.9, 1, P.RED],
  ];
  let thrust = 0; // the eased thrust, as a share of the gauge

  // the plate: blue-grey paint worn through to the yellow-green zinc chromate primer here and there, its lighter
  // edge, held by quarter-turn fasteners at its corners and along its top; each instrument's name stencilled over it
  function drawPlate(L: Layout, w: number) {
    const shape = L.roundRect(X - 1, Y - 1, w + 2, H + 2, 1.2);
    L.housing(shape, { colour: P.JET_PLATE, material: "avionics" });
    L.worn(shape, { seed: 31, primer: P.ZINC_CHROMATE, scuffs: 34, fade: 0.5, grime: 0.8 });
    if (L.pass() === "base") {
      const ctx = L.ctx();
      ctx.beginPath();
      shape.trace(ctx);
      ctx.lineWidth = 0.5;
      ctx.strokeStyle = kit.css(P.JET_RIM, 0.75);
      ctx.stroke();
    }
    const rnd = kit.rng(5);
    for (const sx of [X + 3, X + w - 3]) for (const sy of [Y + 3, Y + H - 3]) L.dzus(sx, sy, 1.5, rnd() * 0.5 - 0.25);
    for (let i = 0; i < 4; i++) L.dzus(CX[i] + PITCH / 2, Y + 3, 1.3, rnd() * 0.5 - 0.25);
    const names = ["AIRSPEED", "ATTITUDE", "ALTITUDE", "HEADING", "VERT VEL"];
    for (let i = 0; i < 5; i++) L.stencil(names[i], CX[i], Y + 4.6, kit.css(P.STENCIL_WHITE, 0.88), 0.34);
  }

  // the yellow and black stripes painted round a weapons caption, as round anything on a fighter's panel that matters
  function hazardFrame(L: Layout, x: number, y: number, w: number, h: number, band: number) {
    if (L.pass() !== "base") return;
    const g = L.ctx();
    g.save();
    g.beginPath();
    g.rect(x - band, y - band, w + band * 2, h + band * 2);
    g.rect(x, y, w, h);
    g.clip("evenodd");
    g.fillStyle = kit.css(P.HAZARD_YELLOW);
    g.fillRect(x - band, y - band, w + band * 2, h + band * 2);
    g.fillStyle = kit.css(P.HAZARD_BLACK);
    for (let sx = x - band - h; sx < x + w + band + h; sx += 2.4) {
      g.beginPath();
      g.moveTo(sx, y + h + band);
      g.lineTo(sx + 1.2, y + h + band);
      g.lineTo(sx + 1.2 + h + band * 2, y - band);
      g.lineTo(sx + h + band * 2, y - band);
      g.closePath();
      g.fill();
    }
    // years of gloves have worn the paint along its edges
    const rnd = kit.rng(9);
    g.fillStyle = kit.css(P.JET_PLATE, 0.8);
    for (let i = 0; i < 22; i++) {
      const t = rnd();
      const top = rnd() < 0.5;
      g.fillRect(x - band + t * (w + band * 2), top ? y - band : y + h + band - 0.3, 0.3 + rnd() * 0.9, 0.3);
    }
    g.restore();
  }

  function caption(L: Layout, f: Frame, col: number, row: number, label: string, key: LampKey) {
    const [on, rgb] = L.lampShows(f, key);
    L.caption(SIDE + col * 18, Y + 27.5 + row * 8.5, 17, 7.5, label, on, rgb, f.glow);
  }

  function draw(f: Frame) {
    const s = f.s;
    const armed = s.heat !== null;
    const L = armed ? ARMED : PLAIN;
    if (L.pass() === "live") {
      if (f.fresh) thrust = 0;
      const target = f.cranking ? f.rpmShare : logic.thrustShare(s.engine, s.throttle, s.brake);
      thrust = kit.ease(thrust, target, f.dt, 700);
      if (Math.abs(thrust - target) > 0.002) L.again();
    }

    const w = armed ? W + ARMED_W : W;
    drawPlate(L, w);
    // the engine gauges' black case, the annunciators' plate under it
    L.gaugeWindow(SIDE - 1, Y + 5.2, armed ? 72.5 : 54.5, 21);
    L.captionBlock(SIDE - 0.8, Y + 27, armed ? 72.6 : 54.6, 17);
    L.airspeed(CX[0], CY, R, logic.knots(f.kmh), KNOTS_TOP, 100, ARCS, f);
    L.horizon(CX[1], CY, R, s.pitch, s.roll, f.glow, "military");
    L.altimeter(CX[2], CY, R, s.altitude, f);
    L.gyro(CX[3], CY, R, s.heading, f);
    L.climb(CX[4], CY, R, s.climb, f);
    caption(L, f, 0, 0, "ENG", "chk");
    caption(L, f, 1, 0, "FUEL", "fuel");
    caption(L, f, 2, 0, "LTS", "lgt");
    const gear = f.powered && f.glow > 0 && (s.gearDown || f.bulb);
    const thr = f.powered ? thrust : 0;
    if (armed) {
      L.small(SIDE + 10, Y + 16, 9, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
      L.small(SIDE + 33.5, Y + 16, 9, 55, thr, "0", "100", "THR %", 0, f);
      L.heat(SIDE + 60.5, Y + 16, 9, 55, f.shown.heat, "WPN", f);
      caption(L, f, 3, 0, "DOOR", "dor");
      hazardFrame(L, SIDE + 36, Y + 36, 35, 7.5, 0.75);
      L.caption(SIDE, Y + 36, 35, 7.5, "GEAR", gear, P.GREEN, f.glow);
      L.caption(SIDE + 36, Y + 36, 35, 7.5, "WPN OVHT", L.heatLamp(f), P.RED, f.glow);
    } else {
      L.small(SIDE + 12.5, Y + 16, 10, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
      L.small(SIDE + 40.5, Y + 16, 10, 55, thr, "0", "100", "THR %", 0, f);
      caption(L, f, 0, 1, "DOOR", "dor");
      L.caption(SIDE + 18, Y + 36, 35, 7.5, "GEAR", gear, P.GREEN, f.glow);
    }
    L.ignition(f, X - 20, Y + H - 17.5);
    const fit = armed ? FIT_ARMED : FIT;
    L.radio("air", fit.x, Y + H - 17.5 - fit.h / 2, fit.w, fit.h, f);
  }

  return { top: BOTTOM - H * Math.max(FIT.K, FIT_ARMED.K), draw };
};

export default jet;
