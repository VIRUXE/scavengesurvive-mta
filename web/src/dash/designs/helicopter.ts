// The helicopter's dashboard (hud/client/dashboards/helicopter.lua): a flat avionics panel of worn grey paint. A
// heading tape over five instruments (airspeed in knots, the artificial horizon, the altimeter in feet, vertical speed
// in thousands of feet a minute, rotor speed in percent with its green band), and on the right the fuel gauge over an
// annunciator panel: ENG, FUEL, LTS, DOOR and a red ROTOR caption while the rotor turns too slowly to fly. An armed one
// (the Hunter: f.s.heat) has a panel one caption wider, grown to the left so that its right edge stays clear of the
// skill bars: the weapons' temperature gauge beside the fuel gauge, and a WPN OVHT caption beside ROTOR that flashes
// red while they overheat.
import type { DesignFactory, Frame, Layout } from "../kit";
import type { LampKey } from "../types";

const helicopter: DesignFactory = (kit) => {
  const { logic, P, ink } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 206;
  const Y = 422;
  const W = 228;
  const H = 52;
  const ARMED_W = 18; // the width an armed helicopter's panel gains: one more column of captions
  // the radio face right of the panel, the whole shifted to stay centred (kit.radioFit); the armed panel's extra
  // column pushes the face out by as much, and the fit shifts it back
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const FIT_ARMED = kit.radioFit(X - 20, X + W + ARMED_W + 1, K);
  const STYLE = { ring: "black", face: "black", material: "avionics" } as const;
  const PLAIN = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, STYLE);
  const ARMED = kit.layout(FIT_ARMED.K, BOTTOM, Y + H, FIT_ARMED.shift, STYLE);
  const R = 14.5;
  const CY = Y + 32;
  const PITCH = 33;
  const CX = [X + 19, X + 19 + PITCH, X + 19 + 2 * PITCH, X + 19 + 3 * PITCH, X + 19 + 4 * PITCH];
  const SIDE = X + 171; // the right-hand column: fuel over the annunciators
  const KNOTS_TOP = 120;
  const ARCS: [number, number, (typeof P)["GREEN"]][] = [
    [0.17, 0.8, P.GREEN],
    [0.8, 0.92, P.AMBER],
    [0.92, 1, P.RED],
  ];
  const ROTOR_TOP = 120; // percent

  function drawRotor(L: Layout, f: Frame) {
    const cx = CX[4];
    const cy = CY;
    const r = R;
    const col = ink(f.glow);
    L.bezel(cx, cy, r);
    L.arc(cx, cy, 120, 0, (logic.ROTOR_LOW * 100) / ROTOR_TOP, r - 1.4, ink(f.glow, P.RED), 1.4);
    L.arc(cx, cy, 120, 90 / ROTOR_TOP, 110 / ROTOR_TOP, r - 1.4, ink(f.glow, P.GREEN), 1.4);
    L.scale(cx, cy, r, 120, ROTOR_TOP, 20, 2, col, 0.36, 10);
    L.text("ROTOR", cx, cy + 5, col, 0.3, 2);
    L.text("% x10", cx, cy + 9, col, 0.3, 2);
    const share = Math.min(1, (f.s.rotor * 100) / ROTOR_TOP);
    L.pointerAt(cx, cy, 120, share, r - 2, 2.5, 1, f.powered);
    L.hub(cx, cy, 1.8);
  }

  function caption(L: Layout, f: Frame, col: number, row: number, span: number, label: string, key: LampKey) {
    const [on, rgb] = L.lampShows(f, key);
    L.caption(SIDE + col * 18, Y + 31.5 + row * 8.5, 17 + (span - 1) * 18, 7.5, label, on, rgb, f.glow);
  }

  function draw(f: Frame) {
    const s = f.s;
    const armed = s.heat !== null;
    const L = armed ? ARMED : PLAIN;
    const w = armed ? W + ARMED_W : W;
    L.panel(X, Y, w, H, "avionics");
    // the right-hand column's black sub-panel: the gauge window over the annunciator block
    L.gaugeWindow(SIDE - 1.5, Y + 5.5, w - 171 - 2, 24.5);
    L.captionBlock(SIDE - 1, Y + 31, armed ? 72 : 54, 17.5);
    L.tape(X + 19 + 2 * PITCH, Y + 4, 96, 8.5, s.heading, f.glow, f.powered);
    L.airspeed(CX[0], CY, R, logic.knots(f.kmh), KNOTS_TOP, 20, ARCS, f);
    L.horizon(CX[1], CY, R, s.pitch, s.roll, f.glow);
    L.altimeter(CX[2], CY, R, s.altitude, f);
    L.climb(CX[3], CY, R, s.climb, f);
    drawRotor(L, f);
    caption(L, f, 0, 0, 1, "ENG", "chk");
    caption(L, f, 1, 0, 1, "FUEL", "fuel");
    caption(L, f, 2, 0, 1, "LTS", "lgt");
    // the rotor turning too slowly to fly, with the engine running: red, flashing; lit in the bulb check
    const low = s.engine && s.rotor < logic.ROTOR_LOW && f.slow;
    const rotor = f.powered && f.glow > 0 && (low || f.bulb);
    if (armed) {
      L.small(SIDE + 17, Y + 19, 11, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
      L.heat(SIDE + 53, Y + 19, 11, 55, f.shown.heat, "WPN", f);
      caption(L, f, 3, 0, 1, "DOOR", "dor");
      L.caption(SIDE, Y + 40, 35, 7.5, "ROTOR", rotor, P.RED, f.glow);
      L.caption(SIDE + 36, Y + 40, 35, 7.5, "WPN OVHT", L.heatLamp(f), P.RED, f.glow);
    } else {
      L.small(SIDE + 26.5, Y + 19, 11, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
      caption(L, f, 0, 1, 1, "DOOR", "dor");
      L.caption(SIDE + 18, Y + 40, 35, 7.5, "ROTOR", rotor, P.RED, f.glow);
    }
    L.ignition(f, X - 20, Y + H - 17.5);
    const fit = armed ? FIT_ARMED : FIT;
    L.radio("air", fit.x, Y + H - 17.5 - fit.h / 2, fit.w, fit.h, f);
  }

  return { top: BOTTOM - H * Math.max(FIT.K, FIT_ARMED.K), draw };
};

export default helicopter;
