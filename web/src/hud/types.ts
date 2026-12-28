// The HUD's part of the contract between Lua (hud/client/main.lua, the view builder) and the page (web/src/hud): what
// the strip down the right edge of the screen is told. The messages themselves are in bridge/protocol.ts.
//
// The page is passive: it is opened once ("open"), then sent the whole view again ("update") whenever anything in it
// changes (Lua builds the view every 200 ms and sends it only when its JSON differs from the last one sent). Its one
// action is "layout" (protocol.ts FromPage): where the held item, the meters and the key tags lie, for the tutorial's
// pointers. Lua fades the whole layer in and out (dead, setHidden, staff spectating); the page does not know.
//
// Every text arrives translated (lang in Lua); the page translates nothing and writes no English of its own except
// HUD_TEXTS, whose dotted keys (data/lang/en.json) arrive with their translation in `texts`.
//
// Tones are Lua's decision, never the page's: hud/shared/logic/bars.lua owns every threshold and sends the result as
// `tone`. The page only shades by the tone it is given (ok / warn / bad, as the inventory's meter slips) and never
// compares a value with a number of its own, so a threshold changes in one place. Nothing blinks: what the dx HUD made
// flash is the "bad" tone here.
//
// Lua's JSON writer drops nil and writes an empty table the same way whether it is a list or a map (as [] or {}).
// The types below are the view after the page's tidy() (as ChatRoot.svelte does); the comments say what tidy() must
// fill in. In short:
//   - may arrive missing: held (-> null), held.ammo (-> absent), voice.transmitting (-> null), vehicle (-> null),
//     clock (-> ""), url (-> ""), combat (-> false), and every optional (?) field;
//   - may arrive as {} instead of [], or missing (-> []): meters, stamps, keys, voice.talking, skills;
//   - may arrive as [] instead of {}, or missing (-> {}): texts;
//   - numbers may arrive as strings or out of range: clamp unit, meter values, skill values, ammo counts.
import type { Tone } from "../bridge/protocol";

// What is in the player's hand: drawn as its 3D model on a scrap of tarp, with a name slip.
export type HeldView = {
  uname: string; // item type; the page picks the 3D model by it (as ItemView.uname)
  name: string; // translated
  // only for a firearm that takes rounds of a calibre (not a liquid sprayer); "12 / 48" in plain type.
  // May arrive missing (-> absent: no ammo line).
  ammo?: { clip: number; reserve: number };
};

// One ten-box meter slip. Only the meters to show are in the list, in the order to draw them (top to bottom); Lua
// leaves out what does not apply (no armour without a worn vest, breath only underwater, protection only with a mask
// on or a cloud in the air, poison only while there is any; none of the survival meters for staff on duty).
export type MeterView = {
  id: "health" | "armour" | "food" | "water" | "breath" | "protection" | "poison";
  label: string; // translated: "Health", "Vest", "Food", "Water", "Breath", "Protection", "Poison"
  value: number; // 0..100, already scaled by Lua (armour points are capped at 100, protection 0..1 is x100)
  // decided in Lua (bars.lua), see the header. The rules Lua keeps there, for reference only:
  //   health     warn below 60, bad below 40 (where the screen starts to darken)
  //   armour     ok
  //   food/water warn below bars.LOW (30), bad below bars.CRITICAL (20)
  //   breath     warn below 50, bad below 25
  //   protection bad while gas gets in (bars.exposed), else ok
  //   poison     warn below bars.POISON_HURTS (40), bad from it up
  tone: Tone;
};

// A condition in effect, drawn as a rubber stamp (amber for warn, red for bad): "Breathing gas".
export type StampView = { label: string; tone: Tone }; // label translated

// One key-action line (hud/shared/logic/keyactions.lua lines, plus the interact and engine-bay lines main.lua adds):
// drawn as a paper tag, the key in plain type, the action in hand. In the order to draw them, top to bottom.
export type KeyView = {
  key: string; // the key's display name: "F", "Y", "NUM+", "LCTRL"
  text: string; // translated: "Pick up", "(Hold) Remove Left Door"
};

// The voice chat's 2D part (the overhead icons stay dx in the world).
export type VoiceView = {
  talking: string[]; // names of the players heard talking now, in order (the local player first, as "Name (You)")
  // the local player is talking: a stamp with the channel ("Talking [Local] - 3 hear you"); translated.
  // tone "bad" when nobody hears them ("Nobody hears you [Local]"), else absent.
  // May arrive missing (-> null: not talking).
  transmitting: { label: string; tone?: "bad" } | null;
};

// One learned skill as a small slip with a bar at the foot of the strip.
export type SkillView = {
  name: string; // translated (an item type's name, or one of hud's SKILL_NAMES)
  value: number; // 0..1, how far it is learned
};

// Everything the strip shows. Sent whole on "open" and on every "update".
export type HudView = {
  unit: number; // the root font size over 16 px: the screen's size, which the page cannot see from its own strip (as ChatView.unit)
  held: HeldView | null; // null: empty hands. Arrives missing for null.
  meters: MeterView[]; // may arrive as {} or missing
  stamps: StampView[]; // may arrive as {} or missing
  clock: string; // the game time, "HH:MM"; "" while it is not shown (staff on duty). Arrives missing for "".
  combat: boolean; // the clock is written in red pencil: the player is in a combat window. Missing means false.
  keys: KeyView[]; // may arrive as {} or missing (nothing to do, or staff spectating)
  voice: VoiceView; // missing (or its talking missing) means nobody talking, not transmitting
  // already cut by Lua to the 10 highest, in the order to draw them; empty while something else covers the corner
  // (a window with the cursor, the tutorial checklist, the help tip), while a defence is being set, or on duty.
  // May arrive as {} or missing.
  skills: SkillView[];
  vehicle: { name: string } | null; // the driven vehicle's name for the title slip; null when not driving. Arrives missing for null.
  url: string; // alt text for the website mark at the foot of the strip ("scavengesurvive-reborn.com"), empty to hide it
  texts: Record<string, string>; // translations of HUD_TEXTS, keyed by the same dotted keys; may arrive as [] or missing
};

// One-off things laid down on the strip, the page times them (protocol.ts "event" on screen "hud"):
//   "skill" { name }  a skill was gained: a "+<name>" slip for 5 s (name translated; the page writes the "+").
//   "area"  { name }  the player walked into another zone: a slip with its name for a few seconds (about 4 s).
// A new one of the same kind replaces the one showing and restarts its time.
export type HudSkillEvent = { name: string };
export type HudAreaEvent = { name: string };

// Every fixed text of the page, by its dotted key (data/lang/en.json, e.g. "hud.page.xyz"). Lua sends
// `texts[key] = lang.text(key)` for this same list and the page asks for t(key). Add a key here and to the Lua side's
// list together (and to en.json).
export const HUD_TEXTS = [] as const;
