// The hovercraft's dashboard (hud/client/dashboards/hovercraft.lua): a console plate of brushed aluminium, worn dull,
// riveted into a frame painted rescue orange, as rescue craft are. It crosses land as well as water, so its speed
// reads in km/h on the left (with an LCD under the pivot); on the right the lift fan's speed in percent, with the
// green band it must sit in to stay on its cushion. Both behind orange anodised bezels on black faces. Between them,
// in a recessed black window, the compass strip over the fuel gauge and three tell-tales (check engine, fuel, lights);
// the marine VHF beside it.
import type { DesignFactory, Frame } from "../kit";
import type { LampKey } from "../types";

const hovercraft: DesignFactory = (kit) => {
  const { logic, P, ink } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 214;
  const Y = 428;
  const W = 212;
  const H = 50;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: P.RESCUE_ORANGE, face: "black", material: "aluminium" });
  const DIAL_R = 21;
  const DIAL_CY = Y + 25.5;
  const SWEEP = 120;
  const SPEEDO_CX = X + 27;
  const LIFT_CX = X + W - 27;
  const FUEL_CY = Y + 27;
  const FUEL_R = 11;
  const TELL_Y = Y + 42;
  const TELL_X = [303.5, 320, 336.5];
  const TELLTALES: LampKey[] = ["chk", "fuel", "lgt"];
  const LIFT_TOP = 100; // percent
  const LIFT_IDLE = 0.6; // the fan's share with the engine idling
  let lift = 0; // the eased fan speed, as a share of the gauge

  // the console: the orange frame, the aluminium plate in it with a rivet at each corner and along its edges, and the
  // window sunk in the plate between the dials
  function drawConsole() {
    L.housing(L.roundRect(X - 1.8, Y - 1.8, W + 3.6, H + 3.6, 3.2), { colour: P.RESCUE_ORANGE, rim: 0.8, lipWidth: 0.4 });
    // salt and sun: the orange faded and scuffed to the grey primer along its edges, here and there to the metal
    L.worn(L.roundRect(X - 1.8, Y - 1.8, W + 3.6, H + 3.6, 3.2), { seed: 23, scuffs: 90 });
    L.housing(L.roundRect(X - 0.2, Y - 0.2, W + 0.4, H + 0.4, 2.2), { material: "aluminium", tint: 0.5, rim: 0.7, shadow: 0.45, tile: 70 });
    for (const rx of [X + 2.4, 270.5, 369.5, X + W - 2.4]) for (const ry of [Y + 2.4, Y + H - 2.4]) L.screw(rx, ry, 0.8, rx + ry);
    L.well(L.roundRect(276, Y + 2.5, 88, H - 4.4, 2.5), P.FACE, 1.1);
  }

  function drawSpeedo(f: Frame) {
    const cx = SPEEDO_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const top = f.speedTop;
    const col = ink(f.glow);
    L.bezel(cx, cy, r);
    L.scale(cx, cy, r, SWEEP, top, logic.speedStep(top), 2, col, 0.5);
    L.text("km/h", cx, cy - 6, col, 0.42, 2);
    L.lcd(cx - 6.5, cy + 6, 13, 5.6, 3, f.powered ? String(Math.floor(f.kmh + 0.5)) : null, P.LCD_INK, f);
    L.needleAt(cx, cy, SWEEP, Math.min(f.shown.speed, top) / top, r - 2, 3.5, 1.1, f.powered);
    L.hub(cx, cy, 2.4);
  }

  function drawLift(f: Frame) {
    const cx = LIFT_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const col = ink(f.glow);
    L.bezel(cx, cy, r);
    L.arc(cx, cy, SWEEP, 0, 0.5, r - 1.6, ink(f.glow, P.RED), 1.8);
    L.arc(cx, cy, SWEEP, LIFT_IDLE, 1, r - 1.6, ink(f.glow, P.GREEN), 1.8);
    L.scale(cx, cy, r, SWEEP, LIFT_TOP, 20, 2, col, 0.5);
    L.text("LIFT", cx, cy - 6, col, 0.42, 2);
    L.text("%", cx, cy + 8.5, col, 0.46, 2);
    L.needleAt(cx, cy, SWEEP, f.powered ? lift : 0, r - 2, 3.5, 1.1, f.powered);
    L.hub(cx, cy, 2.4);
  }

  function draw(f: Frame) {
    // the fan's needle eases once a frame, in the live pass (the cached passes draw no needles)
    if (L.pass() === "live") {
      if (f.fresh) lift = 0;
      const target = f.s.engine ? LIFT_IDLE + (1 - LIFT_IDLE) * f.rpmShare : 0;
      const want = f.cranking ? f.rpmShare : target;
      lift = kit.ease(lift, want, f.dt, 500);
      if (Math.abs(lift - want) > 0.002) L.again();
    }
    drawConsole();
    drawSpeedo(f);
    drawLift(f);
    L.tape(320, Y + 3.5, 78, 8.5, f.s.heading, f.glow, f.powered);
    L.small(320, FUEL_CY, FUEL_R, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
    L.telltales(f, TELLTALES, TELL_X, TELL_Y);
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("marine", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  return { top: BOTTOM - H * FIT.K, draw };
};

export default hovercraft;
