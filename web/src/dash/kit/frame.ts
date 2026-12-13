// The frame a design's draw(f) gets: the tidied view with its continuous channels smoothed by the page (needles, key
// angle, attitude, heading, wire sway), shaped like the dx frame (hud/client/dashboard.lua M.draw) so a design ports
// line by line: f.shown.speed, f.rpmShare, f.s.heading, f.keyAngle, f.ign, f.radio, f.lamps ...
import type { DashView, LampKey, Rgb } from "../types";

export type Ign = DashView["ign"] & { now: number }; // now: the page's clock in ms (the wires' buzz)

export type Frame = {
  view: DashView; // as Lua sent it (tidied, not smoothed)
  powered: boolean;
  glow: number;
  bulb: boolean;
  slow: boolean; // Lua's logic.lit("slow", now) for this view: what a design used logic.lit("slow", f.now) for
  fast: boolean; // logic.lit("fast", now)
  kmh: number; // the true speed, for digits (not smoothed: digits jump)
  speedTop: number;
  topKmh: number;
  gear: number;
  cranking: boolean;
  rpmShare: number; // smoothed
  shown: { speed: number; fuel: number; volts: number; heat: number }; // smoothed needles (heat 0 with no weapon)
  // the vehicle's state as the dx f.s had it: attitude and the rest smoothed, the booleans as sent
  s: {
    engine: boolean; lights: boolean; locked: boolean; handbrake: boolean; throttle: boolean; brake: boolean;
    pitch: number; roll: number; heading: number; altitude: number; climb: number; rotor: number; gearDown: boolean;
    heat: number | null; // null in a vehicle with no weapon: what an armed design checks
  };
  lamps: Record<LampKey, { on: boolean; rgb: Rgb }>;
  keyPos: "off" | "acc" | "start";
  keyAngle: number; // smoothed
  ign: Ign; // join and sway smoothed, spark advanced by the page's clock between views
  radio: DashView["radio"];
  heatLamp: boolean;
  now: number; // ms, the page's clock
  dt: number; // ms since the last frame drawn (0 on the first): for a design's own eased needles (kit.ease)
  fresh: boolean; // the first frame in this vehicle: a design's own needles go back to rest
};
