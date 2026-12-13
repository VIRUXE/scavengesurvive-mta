// The constants and pure rules of hud/shared/logic/dashboard.lua that the designs draw with (kit.logic), ported as
// they are so a design's numbers read the same in both. Rules that decide something (which lamp is lit, the
// performances) stay in Lua and arrive in the view; only what shapes a scale lives here.
import type { Rgb } from "../types";

const RED: Rgb = [0xff, 0x22, 0x22];
const AMBER: Rgb = [0xff, 0xa8, 0x00];
const GREEN: Rgb = [0x33, 0xff, 0x33];

export const logic = {
  RED,
  AMBER,
  GREEN,
  IDLE_RPM: 800,
  MAX_RPM: 7000,
  REDLINE: 0.85,
  SHIFT: 0.9,
  FUEL_LOW: 0.15,
  FUEL_RESERVE: 0.05,
  HEAT_WARN: 0.8,
  ROTOR_FULL: 0.2,
  ROTOR_LOW: 0.8,
  VOLTS_MIN: 8,
  VOLTS_MAX: 16,
  VOLTS_LOW: 10.5,
  // where the key points in each position, degrees clockwise from straight up
  KEY_ORDER: ["off", "acc", "start"] as const,
  KEY_ANGLES: { off: -45, acc: 0, start: 45 } as Record<"off" | "acc" | "start", number>,
  // the lamps left to right and their lit colours (LAMPS + FUEL_LAMP)
  LAMP_COLOURS: { bat: RED, chk: AMBER, lgt: GREEN, dor: GREEN, hbk: RED, fuel: AMBER } as Record<string, Rgb>,

  /** The numbered step on a speedometer of full scale `top`. */
  speedStep(top: number) {
    return top > 160 ? 40 : 20;
  },
  /** The speedometer's full scale for a handling top speed: rounded up to a step, never under 120 or over 320. */
  speedScale(maxKmh: number | null | undefined) {
    const top = Math.max(120, Math.min(320, (maxKmh || 160) * 1.1));
    const step = top > 160 ? 40 : 20;
    return Math.ceil(top / step) * step;
  },
  /** The voltmeter needle's share 0..1 for a voltage. */
  voltShare(v: number) {
    return Math.max(0, Math.min(1, ((v || 0) - 8) / (16 - 8)));
  },
  knots(kmh: number) {
    return (kmh || 0) / 1.852;
  },
  /** A knots dial's full scale and numbered step for a handling top speed in km/h: never under 40. */
  knotScale(maxKmh: number | null | undefined): [number, number] {
    const top = Math.max(40, ((maxKmh || 100) * 1.1) / 1.852);
    const step = top > 80 ? 20 : 10;
    return [Math.ceil(top / step) * step, step];
  },
  /** A propeller engine's revs as a share of its scale. */
  propShare(engine: boolean, throttle: boolean, brake: boolean) {
    if (!engine) return 0;
    return throttle ? 0.88 : brake ? 0.22 : 0.45;
  },
  /** A jet engine's thrust as a share of its gauge. */
  thrustShare(engine: boolean, throttle: boolean, brake: boolean) {
    if (!engine) return 0;
    return throttle ? 1 : brake ? 0.15 : 0.3;
  },
  heatWarning(share: number | null | undefined) {
    return (share || 0) > 0.8;
  },
};

export type Logic = typeof logic;
