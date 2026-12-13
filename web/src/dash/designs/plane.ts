// The plane's dashboard (hud/client/dashboards/plane.lua): the flight instruments in a row as a light aircraft has
// them, on a panel of worn grey paint: airspeed in knots, the artificial horizon, the altimeter in feet, the
// directional gyro and vertical speed, and on the right the fuel gauge and engine revs in one black case over an
// annunciator panel: ENG, FUEL, LTS, DOOR and a green GEAR caption while the undercarriage is down.
import type { DesignFactory, Frame } from "../kit";
import type { LampKey, Rgb } from "../types";

const plane: DesignFactory = (kit) => {
  const { logic, P } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 206;
  const Y = 426;
  const W = 228;
  const H = 48;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "black", face: "black", material: "avionics" });
  const R = 15;
  const CY = Y + 28;
  const PITCH = 33;
  const CX = [X + 20, X + 20 + PITCH, X + 20 + 2 * PITCH, X + 20 + 3 * PITCH, X + 20 + 4 * PITCH];
  const SIDE = X + 171;
  const KNOTS_TOP = 180;
  const ARCS: [number, number, Rgb][] = [
    [0.2, 0.45, P.LIT_INK],
    [0.3, 0.75, P.GREEN],
    [0.75, 0.92, P.AMBER],
    [0.92, 1, P.RED],
  ];
  let revs = 0; // the eased engine revs, as a share of the gauge

  function caption(f: Frame, col: number, row: number, label: string, key: LampKey) {
    const [on, rgb] = L.lampShows(f, key);
    L.caption(SIDE + col * 18, Y + 27.5 + row * 8.5, 17, 7.5, label, on, rgb, f.glow);
  }

  function draw(f: Frame) {
    const s = f.s;
    if (L.pass() === "live") {
      if (f.fresh) revs = 0;
      const target = f.cranking ? f.rpmShare : logic.propShare(s.engine, s.throttle, s.brake);
      revs = kit.ease(revs, target, f.dt, 400);
      if (Math.abs(revs - target) > 0.002) L.again();
    }

    L.panel(X, Y, W, H, "avionics");
    // the engine gauges' black case, the annunciators' plate under it
    L.gaugeWindow(SIDE - 1, Y + 5.2, 54.5, 21);
    L.captionBlock(SIDE - 0.8, Y + 27, 54.6, 17);
    L.airspeed(CX[0], CY, R, logic.knots(f.kmh), KNOTS_TOP, 30, ARCS, f);
    L.horizon(CX[1], CY, R, s.pitch, s.roll, f.glow);
    L.altimeter(CX[2], CY, R, s.altitude, f);
    L.gyro(CX[3], CY, R, s.heading, f);
    L.climb(CX[4], CY, R, s.climb, f);
    L.small(SIDE + 12.5, Y + 16, 10, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
    L.small(SIDE + 40.5, Y + 16, 10, 55, f.powered ? revs : 0, "0", "MAX", "RPM", 0, f);
    caption(f, 0, 0, "ENG", "chk");
    caption(f, 1, 0, "FUEL", "fuel");
    caption(f, 2, 0, "LTS", "lgt");
    caption(f, 0, 1, "DOOR", "dor");
    const gear = f.powered && f.glow > 0 && (s.gearDown || f.bulb);
    L.caption(SIDE + 18, Y + 36, 35, 7.5, "GEAR", gear, P.GREEN, f.glow);
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("air", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  return { top: BOTTOM - H * FIT.K, draw };
};

export default plane;
