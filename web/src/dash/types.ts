// The driver's dashboard: the contract between Lua (the hud resource's dashboard controller) and the page
// (web/src/dash, built into hud/dash/). The messages themselves are in bridge/protocol.ts (screen "dash").
//
// The page is passive and has a browser of its own, a strip along the bottom of the screen: Lua opens it ("open") once
// the page is ready and the player drives something with a dashboard, then sends the whole view again ("update")
// whenever its JSON differs from the last one sent, at most every 33 ms. While nobody drives nothing is sent; Lua shows
// and hides the layer itself (web.show), the page never does.
//
// Lua stays the source of truth for every rule: which lamp is lit (flashing phases included), the crank and stall
// performances, the rev needle, the key's angle. The page draws what it is told and only smooths the continuous
// channels (needles, key angle, horizon, heading, wire sway) between two views. Values are rounded in Lua so that a
// parked vehicle sends nothing: shares to 3 decimals, km/h and degrees to 1, feet to whole numbers, feet per minute
// to tens, glow to 2 decimals.
//
// Units: the page keeps hud's 640 x 480 canvas, so every dx design ports with its numbers. A canvas point (x, y) is
// the page pixel ((x - x0) * px, (y - y0) * px).
//
// The page sends one action, "layout" { design, top, radio } (protocol.ts FromPage), when the design showing or the
// size changes: design is the DesignName the view asked for (what the report is for, so Lua can drop a late one for a
// design it no longer shows; the page may be drawing the standard design in its place), top the canvas y of the
// design's top edge, radio the radio face's box in page pixels (absent when the design shows no face).
//
// Lua's JSON writer drops nil and writes an empty table the same way whether it is a list or a map. The types below
// are the view after the page's tidy() (web/src/dash/tidy.ts); what tidy() fills in:
//   - may arrive missing: heat (-> null), ign.spark (-> null), ign.tool (-> null), radio.freq and radio.quality
//     (-> null), every boolean (-> false), every number (-> 0, or 1 for px), lamps or any one lamp (-> off, its own
//     colour), radio (-> no set: kind "", off), ign (-> look "key", nothing moving), key (-> off at its OFF angle);
//   - may arrive as {} instead of [], or missing (-> []): ign.colours; ign.sway (-> [0, 0]);
//   - numbers may arrive as strings or out of range: clamp shares to 0..1, glow to 0..1, px to a sane range;
//   - an unknown design name -> "standard"; an unknown key position or ignition look -> "off" / "key".
export type DesignName =
  | "standard" | "sports" | "classic" | "offroad" | "truck" | "plant" | "tank" | "motorbike" | "scooter" | "quad"
  | "boat" | "hovercraft" | "helicopter" | "plane" | "jet";
export type Rgb = [number, number, number];
export type LampKey = "bat" | "chk" | "lgt" | "dor" | "hbk" | "fuel";

export type DashView = {
  // place
  px: number; half: number; x0: number; y0: number;
  // which dashboard, of which vehicle
  design: DesignName;
  vehicle: number;      // a number that changes when the driver sits in another vehicle (needles go back to rest)
  model: number;        // the vehicle type's model id
  speedTop: number;     // km/h, the speedometer's full scale (logic.speedScale)
  topKmh: number;       // the handling's top speed (0 when unknown)
  // power and light
  powered: boolean;     // the panel has power
  glow: number;         // backlight 0..1 (0 unpowered, 0.75 ACC, 1 running; flickers in a failing crank)
  bulb: boolean;        // the bulb check of a crank: every lamp and caption lit
  slow: boolean;        // logic.lit("slow", now): the phase of a slow flash, for captions a design flashes itself
  fast: boolean;        // logic.lit("fast", now)
  // needles (already eased by Lua)
  kmh: number;          // the true speed, for digits
  speed: number;        // the speedometer needle, km/h
  rpm: number;          // the rev needle, share 0..1 of MAX_RPM
  fuel: number;         // share 0..1
  volts: number;        // share 0..1 of the 8..16 V scale
  heat: number | null;  // weapon heat share 0..1 (eased); null in a vehicle with no weapon. JSON: missing -> null
  heatLamp: boolean;    // the overheat caption is lit now (flashing phase included)
  cranking: boolean;
  gear: number;
  // the tell-tales: what L.lampShows(f, key) answered, flashing included
  lamps: Record<LampKey, { on: boolean; rgb: Rgb }>;
  // the ignition
  key: { pos: "off" | "acc" | "start"; angle: number }; // angle: degrees clockwise from straight up, already stepped
  ign: {
    look: "key" | "empty" | "wires" | "forced";
    join: number;       // the two bare ends: 0 apart .. 1 touching, under 0 flung wider
    jiggle: number;     // degrees the barrel shakes
    spark: number | null; // ms since the ends touched, while they spark. JSON: missing -> null
    flash: number;      // 0..1
    tool: "screwdriver" | "pick" | null; // JSON: missing -> null
    seed: number;
    colours: Rgb[];     // the four wires (look "wires"); JSON: missing or {} -> []
    sway: [number, number]; // the two swings, in design units
    buzz: boolean;      // the running engine shakes the wires
  };
  // the vehicle's radio set
  radio: {
    kind: string;       // "" when the vehicle has none; "dispatch" shows the dispatch face whatever the design
    on: boolean;
    freq: number | null;
    quality: number | null; // 0..1, null when not known
    transmitting: boolean;
  };
  // state the designs read
  engine: boolean; lights: boolean; locked: boolean; handbrake: boolean;
  throttle: boolean;    // getPedControlState(localPlayer, "accelerate")
  brake: boolean;       // getPedControlState(localPlayer, "brake_reverse")
  pitch: number; roll: number; heading: number; // degrees
  altitude: number;     // feet
  climb: number;        // feet per minute
  rotor: number;        // share of flying speed (helicopters), else 0
  gearDown: boolean;
};

export const DESIGN_NAMES: readonly DesignName[] = [
  "standard", "sports", "classic", "offroad", "truck", "plant", "tank", "motorbike", "scooter", "quad",
  "boat", "hovercraft", "helicopter", "plane", "jet",
];
export const LAMP_KEYS: readonly LampKey[] = ["bat", "chk", "lgt", "dor", "hbk", "fuel"];

// The page's one action (protocol.ts FromPage "layout"): design is the view's design the report is for, top a canvas
// y, radio in page pixels.
export type DashLayout = { design: DesignName; top: number; radio?: { x: number; y: number; w: number; h: number } };
