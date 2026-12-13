// The dashboard's own colours: the paint, metal, glass, print and lamps of the object. Every colour the kit and the
// designs draw with lives here (as an Rgb triple, turned into CSS by kit/paint.ts), so a design names a colour and
// never writes a literal. Lamp colours are the dx ones (hud/shared/logic/dashboard.lua), so a lamp reads the same.
import type { Rgb } from "./types";

export const P = {
  // the housing
  HOOD: [14, 14, 16] as Rgb,
  HOOD_RIM: [58, 58, 62] as Rgb,
  HOOD_EDGE: [90, 90, 96] as Rgb,
  SHADOW: [0, 0, 0] as Rgb, // what any part casts on the world or on the part under it
  LIGHT: [255, 248, 236] as Rgb, // the one lamp, top left: highlights on edges and metal
  // dial faces and metal
  FACE: [6, 6, 8] as Rgb,
  WELL: [3, 3, 4] as Rgb, // the dark wall of a recessed dial
  CHROME: [150, 150, 156] as Rgb,
  CHROME_DARK: [48, 48, 52] as Rgb,
  CHROME_LIGHT: [236, 238, 242] as Rgb,
  STEEL_BLUE: [92, 100, 116] as Rgb, // the sky caught in polished metal
  KNURL: [26, 26, 28] as Rgb,
  KNURL_LIGHT: [92, 92, 98] as Rgb,
  // print and lamps
  UNLIT_LAMP: [38, 38, 40] as Rgb,
  UNLIT_INK: [62, 62, 64] as Rgb, // printed markings with the backlight off: dull grey, barely readable
  LIT_INK: [240, 232, 214] as Rgb, // warm white backlight
  NEEDLE_LIT: [255, 72, 30] as Rgb,
  NEEDLE_DARK: [96, 40, 26] as Rgb,
  NEEDLE_CORE: [255, 196, 150] as Rgb, // the hot line along a lit needle
  LCD_BACK: [10, 16, 12] as Rgb,
  LCD_INK: [120, 255, 170] as Rgb,
  LENS: [8, 8, 10] as Rgb, // the smoked lens over the tell-tales
  AMBER: [0xff, 0xa8, 0x00] as Rgb,
  GREEN: [0x33, 0xff, 0x33] as Rgb,
  RED: [0xff, 0x22, 0x22] as Rgb,
  SKY: [60, 130, 210] as Rgb,
  GROUND: [120, 78, 40] as Rgb,
  // the ignition
  TICK_OFF: [170, 170, 170] as Rgb,
  KEY: [235, 200, 95] as Rgb, // the key's brass bow
  KEY_EDGE: [110, 85, 30] as Rgb,
  KEY_SHINE: [255, 240, 190] as Rgb,
  KEY_DEEP: [72, 52, 18] as Rgb,
  SLOT: [0, 0, 0] as Rgb,
  WIRE_EDGE: [12, 12, 14] as Rgb,
  COPPER: [214, 128, 62] as Rgb,
  COPPER_DARK: [120, 62, 26] as Rgb,
  COPPER_TIP: [255, 196, 120] as Rgb,
  SPARK_CORE: [255, 250, 225] as Rgb,
  SPARK_HALO: [150, 190, 255] as Rgb,
  SPARK_FLY: [255, 200, 70] as Rgb,
  GOUGE: [206, 206, 212] as Rgb,
  STEEL: [176, 180, 188] as Rgb,
  STEEL_EDGE: [60, 62, 68] as Rgb,
  HANDLE: [190, 44, 34] as Rgb,
  HANDLE_EDGE: [84, 18, 14] as Rgb,
  HANDLE_SHINE: [240, 130, 110] as Rgb,
  // the radio faces
  CLASSIC_BODY: [30, 18, 16] as Rgb,
  IVORY_LIT: [236, 228, 200] as Rgb,
  IVORY_DARK: [96, 94, 88] as Rgb,
  RADIO_PRINT: [34, 28, 24] as Rgb,
  CASSETTE: [34, 34, 38] as Rgb,
  REEL: [70, 70, 76] as Rgb,
  SPORTS_INK: [120, 200, 255] as Rgb,
  CB_BODY: [58, 60, 62] as Rgb,
  LED_RED: [255, 44, 30] as Rgb,
  LED_BACK: [22, 4, 4] as Rgb,
  MARINE_BODY: [16, 20, 30] as Rgb,
  MARINE_BACK: [40, 26, 6] as Rgb,
  MARINE_INK: [255, 176, 40] as Rgb,
  MARINE_KEY: [150, 24, 20] as Rgb,
  AIR_BODY: [40, 44, 48] as Rgb,
  DISPATCH_BODY: [20, 22, 26] as Rgb,
  DISPATCH_RED: [220, 30, 30] as Rgb,
  DISPATCH_BLUE: [40, 80, 230] as Rgb,
  SIGNAL: [0x33, 0xff, 0x33] as Rgb,
  BUTTON: [30, 30, 33] as Rgb,
  // the sports car
  SPORTS_LIP: [200, 30, 24] as Rgb,
  SPORTS_RING: [170, 34, 28] as Rgb,
  SPORTS_NEEDLE: [255, 214, 0] as Rgb,
  // the classic car: dark print on its ivory faces, the warm lamp behind them
  CLASSIC_PRINT: [30, 22, 16] as Rgb,
  CLASSIC_RED: [168, 26, 20] as Rgb,
  BACKLIGHT: [255, 206, 140] as Rgb,
  // the truck: the dark edge of its aluminium plate
  TRUCK_RIM: [40, 42, 46] as Rgb,
  GRIME: [38, 30, 20] as Rgb, // road dust and old hands, settled along the foot of a plate
  // weathered paint (L.worn): the grey the sun bleaches it towards, the primer and the metal its scuffs go down to
  FADED: [196, 192, 182] as Rgb,
  PRIMER: [128, 124, 116] as Rgb,
  // the truck's maker's plate (steel, its stamped ink) and the embossing tape a driver labelled things with
  DATA_PLATE: [138, 136, 128] as Rgb,
  DATA_INK: [22, 21, 19] as Rgb,
  DYMO_RED: [150, 30, 28] as Rgb,
  DYMO_BLACK: [26, 26, 28] as Rgb,
  DYMO_INK: [236, 234, 226] as Rgb,
  // the jet's panel: the zinc chromate primer under its paint, its stencils, the stripes round a weapons caption
  ZINC_CHROMATE: [150, 156, 92] as Rgb,
  STENCIL_WHITE: [214, 212, 200] as Rgb,
  HAZARD_YELLOW: [214, 172, 40] as Rgb,
  HAZARD_BLACK: [22, 22, 22] as Rgb,
  // the 4x4: its lip, and the painted cards of its inclinometers
  SAND: [196, 168, 110] as Rgb,
  // the plant machine: its hazard tape, and the stencil paint on its yellow plate
  TAPE_YELLOW: [236, 190, 20] as Rgb,
  TAPE_BLACK: [16, 16, 16] as Rgb,
  STENCIL: [24, 22, 18] as Rgb,
  STENCIL_RED: [150, 24, 16] as Rgb,
  // the armoured vehicle: its dials' pale service green print, its rivets
  SERVICE: [196, 214, 150] as Rgb,
  OLIVE_RIVET: [96, 108, 66] as Rgb,
  OLIVE_SHADE: [30, 36, 20] as Rgb,
  // dark print on the pale faces of the scooter and the boat
  DIAL_PRINT: [26, 26, 32] as Rgb,
  DIAL_RED: [176, 26, 20] as Rgb,
  // the scooter's mint anodised bezel, the quad's orange shell in its rubber edge, the hovercraft's rescue orange
  SCOOTER_MINT: [150, 208, 190] as Rgb,
  QUAD_RUBBER: [40, 40, 42] as Rgb,
  QUAD_SHELL: [204, 96, 22] as Rgb,
  RESCUE_ORANGE: [226, 108, 20] as Rgb,
  // the aircraft: the attitude ball's paint, the orange aircraft symbols, the white pointers (lit by the panel's lamps
  // and dim without them), the annunciators' black frames, the jet's blue-grey plate and its edge
  AI_SKY: [92, 140, 178] as Rgb,
  AI_SKY_HIGH: [40, 74, 112] as Rgb,
  AI_GROUND: [108, 72, 42] as Rgb,
  AI_GROUND_LOW: [44, 28, 16] as Rgb,
  AI_PAINT: [238, 234, 222] as Rgb,
  AI_SYMBOL: [255, 126, 22] as Rgb,
  POINTER: [246, 242, 230] as Rgb,
  POINTER_DIM: [128, 126, 120] as Rgb,
  CAPTION_FRAME: [16, 16, 18] as Rgb,
  JET_PLATE: [18, 24, 36] as Rgb,
  JET_RIM: [74, 88, 112] as Rgb,
  // the fighter's attitude ball: grey sky, black ground, black marks on the grey
  AI_GREY: [150, 150, 144] as Rgb,
  AI_GREY_HIGH: [104, 104, 100] as Rgb,
  AI_BLACK: [30, 30, 32] as Rgb,
  AI_BLACK_LOW: [12, 12, 14] as Rgb,
  AI_MARK_DARK: [22, 22, 24] as Rgb,
  // the procedural stand-ins for the material pictures (kit/assets.ts), used until the art is in web/src/assets/dash
  VINYL: [24, 24, 26] as Rgb,
  CARBON_DARK: [10, 10, 12] as Rgb,
  CARBON_LIGHT: [58, 60, 66] as Rgb,
  WALNUT: [92, 50, 26] as Rgb,
  WALNUT_DARK: [44, 20, 10] as Rgb,
  ALUMINIUM: [150, 152, 156] as Rgb,
  OLIVE: [70, 78, 44] as Rgb,
  YELLOW: [214, 168, 24] as Rgb,
  GELCOAT: [214, 210, 196] as Rgb,
  AVIONICS: [58, 62, 66] as Rgb,
  PLASTIC: [22, 22, 24] as Rgb,
  RUST: [110, 58, 30] as Rgb,
  IVORY_FACE: [218, 206, 172] as Rgb,
};

// The four wires' insulation colours come from Lua (ign.colours); this one stands in for a missing colour.
export const WIRE_FALLBACK: Rgb = [64, 64, 70];
