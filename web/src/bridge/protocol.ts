// The contract between the game (Lua: the resource that owns the page, through the `lib` module `webview`) and the page.
//
// Lua -> page: `window.webui.receive(<JSON text of ToPage[]>)`, called through executeBrowserJavascript, at most once a
//   frame, only after the page sent { t: "ready" }.
// Page -> Lua: `mta.triggerEvent("webuiMessageSent", <JSON text of one FromPage>)`.
//
// Lua stays the source of truth. The page shows what it is told, asks for things to happen, and never assumes a
// request worked: the next "open"/"update" of the screen (or a "refuse") is the answer.

import type { ChatView, Line } from "../chat/types";

export type ToPage =
  // the chat (the chat resource's page): always shown, so it is opened once and never closed
  | { t: "open" | "update"; screen: "chat"; data: ChatView }
  | { t: "event"; screen: "chat"; name: "line"; data: Line } // a line arrived
  | { t: "event"; screen: "chat"; name: "translated"; data: { id: number; text: string; from: string } } // a line's translation
  | { t: "event"; screen: "chat"; name: "cleared"; data: object } // staff cleared the chat
  // the player pressed the chat key (on) or Lua took the keyboard back; players: who a player box offers
  | { t: "event"; screen: "chat"; name: "members"; data: { query: string; names: string[] } }
  | { t: "event"; screen: "chat"; name: "input"; data: { on: boolean; players?: string[] } }
  | { t: "open"; screen: "inventory"; data: InventoryView } // show the screen (again: replaces what it shows)
  | { t: "update"; screen: "inventory"; data: InventoryView } // same payload, the screen is already open
  | { t: "event"; screen: "inventory"; name: "refuse"; data: { key: string; text: string } } // a request was refused; text is translated
  // the screen is gone. After the page itself closed it ("closed") or Lua closed it, this comes only once Lua has faded
  // the drawn layer out (lib/modules/webview.lua), so the page keeps its last picture until then; a forced close
  // (knocked out, death) sends it at once. An "open" of the screen before it means it was opened again mid-fade.
  | { t: "close"; screen: string }
  | { t: "key"; key: string }; // a key Lua forwards because the page never gets it: "escape"

export type FromPage =
  | { t: "action"; screen: "chat"; action: "send"; args: { text: string } } // a line or a "/command with its arguments"
  | { t: "action"; screen: "chat"; action: "channel"; args: { id: string } } // write to this channel from now on
  | { t: "action"; screen: "chat"; action: "members"; args: { query: string } }
  | { t: "action"; screen: "chat"; action: "closed"; args: object } // the player is done typing (sent, or Escape)
  | { t: "ready"; agent: string; reducedMotion?: boolean } // the page loaded; agent = navigator.userAgent; reducedMotion: the player's system asks for less motion
  | { t: "action"; screen: "inventory"; action: "move"; args: { key: string; to: string } } // drag an item into a box (box id)
  | { t: "action"; screen: "inventory"; action: "act"; args: { key: string; id: string } } // one of the item's own actions
  | { t: "closed"; screen: string } // the player closed the screen on the page (Escape, a click on the empty bench); wait for "close"
  | { t: "error"; text: string }; // an uncaught error in the page, for the game log

export type ItemView = {
  key: string; // unique on the screen and stable between updates: "<box id>:<item id>"
  uname: string; // item type; the page picks the 3D model by it
  name: string; // translated
  detail?: string; // translated state in a few words: "12 rounds", "half full", "worn"
  size: number; // room it takes in a box
  tip?: string; // translated "what is this for"
  actions: { id: string; label: string }[]; // translated; the first is what a double click does
};

export type BoxView = {
  id: string; // "ground", "hand", "pockets", "bag", "side", "gear:<slot>"
  kind: "ground" | "hand" | "pockets" | "bag" | "side" | "gear";
  title: string; // translated: "Pockets", "Backpack", "Trunk of the Sadler", "Head"
  room: number | null; // capacity in size units; null = no limit shown (ground, hand, gear)
  items: ItemView[];
  // what the things lie on: a bag lining ("ripstop", "cordura", "canvas", "leather", "satin"), a container floor ("carpet",
  // "bed", "plywood", "wood", "cardboard", "steel", "canvas", "glovebox") or the ground under the player ("ground:<kind>")
  surface?: string;
  takeOnly?: boolean; // nothing can be put in (a snack machine)
  empty?: string; // translated text shown when it holds nothing
};

export type Tone = "ok" | "warn" | "bad";

// The character's state, drawn as a casualty card: wounds marked on a body chart, the needs as meters, the rest as stamps.
export type HealthView = {
  parts: { id: "head" | "torso" | "armR" | "armL" | "groin" | "legR" | "legL"; label: string; wounds: number }[];
  bleed: { on: boolean; label: string; text: string }; // "Bleed", "0.12"
  meters: { id: "food" | "water" | "ko"; label: string; text: string; value: number; tone: Tone }[]; // value 0..100
  tags: { label: string; tone: Tone }[]; // infections, poison, drugs in effect
};

export type InventoryView = {
  boxes: BoxView[]; // "side" and "bag" are absent when there is none
  health: HealthView;
  texts: Record<string, string>; // translations of UI_TEXTS, keyed by the English
};

// Every fixed text of the page, in English. Lua sends `texts[english] = translation` (lang.text); {curly} parts are
// filled in by the page.
export const UI_TEXTS = [
  "{free} free of {room}",
  "Needs {size}, only {free} free",
  "{title} is full",
  "Nothing can be put in here",
  "Nothing here",
  "Drag to move. Double click for the first action. Right click for all of them.",
  "Close",
] as const;
