// The contract between the game (Lua: the resource that owns the page, through the `lib` module `webview`) and the page.
//
// Lua -> page: `window.webui.receive(<JSON text of ToPage[]>)`, called through executeBrowserJavascript, at most once a
//   frame, only after the page sent { t: "ready" }.
// Page -> Lua: `mta.triggerEvent("webuiMessageSent", <JSON text of one FromPage>)`.
//
// Lua stays the source of truth. The page shows what it is told, asks for things to happen, and never assumes a
// request worked: the next "open"/"update" of the screen (or a "refuse") is the answer.

import type { HelpView } from "../help/types";
import type { TutorialView } from "../tutorial/types";
import type { ChatView, Line } from "../chat/types";
import type { DashLayout, DashView } from "../dash/types";
import type { HudAreaEvent, HudSkillEvent, HudView } from "../hud/types";
import type { NotesProgressEvent, NotesTextEvent, NotesTipEvent, NotesView } from "../notes/types";

export type ToPage =
  | { t: "open" | "update"; screen: "tutorial"; data: TutorialView }
  | { t: "open" | "update"; screen: "help"; data: HelpView }
  // the chat (the chat resource's page): always shown, so it is opened once and never closed
  | { t: "open" | "update"; screen: "chat"; data: ChatView }
  | { t: "event"; screen: "chat"; name: "line"; data: Line } // a line arrived
  | { t: "event"; screen: "chat"; name: "translated"; data: { id: number; text: string; from: string } } // a line's translation
  | { t: "event"; screen: "chat"; name: "cleared"; data: object } // staff cleared the chat
  // the player pressed the chat key (on) or Lua took the keyboard back; players: who a player box offers
  | { t: "event"; screen: "chat"; name: "members"; data: { query: string; names: string[] } }
  | { t: "event"; screen: "chat"; name: "input"; data: { on: boolean; players?: string[] } }
  // the HUD strip (the hud resource's page): passive like the chat, opened once and never closed; "update" carries the
  // whole view again, sent only when it changed. Its one action is "layout" (FromPage). Events are slips the page times itself.
  | { t: "open" | "update"; screen: "hud"; data: HudView }
  | { t: "event"; screen: "hud"; name: "skill"; data: HudSkillEvent } // a skill was gained: "+<name>" for 5 s
  | { t: "event"; screen: "hud"; name: "area"; data: HudAreaEvent } // a new zone was entered: its name for a few seconds
  // the driver's dashboard (the hud resource's second page, web/src/dash): passive, opened while the player drives a
  // vehicle with a dashboard; "update" carries the whole view again, at most every 33 ms and only when it changed
  | { t: "open" | "update"; screen: "dash"; data: DashView }
  // the notes band (the ui resource's page): passive, opened once and never closed; "update" only when unit or texts
  // change. What it shows comes as events, each timed by the page from its ms (0 = until the matching "...Hidden").
  // The empty events carry {} (which Lua may send as []). The page sends no action.
  | { t: "open" | "update"; screen: "notes"; data: NotesView }
  | { t: "event"; screen: "notes"; name: "text"; data: NotesTextEvent } // the action text (replaces the one showing)
  | { t: "event"; screen: "notes"; name: "textHidden"; data: object } // take the action text away now
  | { t: "event"; screen: "notes"; name: "tip"; data: NotesTipEvent } // the help tip (replaces the one showing)
  | { t: "event"; screen: "notes"; name: "tipHidden"; data: object } // take the help tip away now
  | { t: "event"; screen: "notes"; name: "progress"; data: NotesProgressEvent } // a hold action runs for ms
  | { t: "event"; screen: "notes"; name: "progressCancelled"; data: object } // the hold action stopped early: take the strip away
  | { t: "open"; screen: "inventory"; data: InventoryView } // show the screen (again: replaces what it shows)
  | { t: "update"; screen: "inventory"; data: InventoryView } // same payload, the screen is already open
  | { t: "event"; screen: "inventory"; name: "refuse"; data: { key: string; text: string } } // a request was refused; text is translated
  // the item whose request now waits for the game's answer, "" once none does; the page shows it only when slow
  | { t: "event"; screen: "inventory"; name: "busy"; data: { key: string } }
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
  // the HUD strip says where its parts lie, so the tutorial can point at them: sent after the first render and whenever one
  // of them moves or changes size (at most once a frame, only when a number changed). A part not on screen is left out.
  | { t: "action"; screen: "hud"; action: "layout"; args: { held?: Rect; meters?: Rect; keys?: Rect } }
  // the dashboard says the canvas y of its top edge and where its radio face lies (page pixels), whenever the design or
  // the size changes (dash/types.ts)
  | { t: "action"; screen: "dash"; action: "layout"; args: DashLayout }
  | { t: "ready"; agent: string; reducedMotion?: boolean } // the page loaded; agent = navigator.userAgent; reducedMotion: the player's system asks for less motion
  | { t: "action"; screen: "inventory"; action: "painted"; args: { revision: number } }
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

// A part of a page: x, y, width, height in CSS pixels from the page's top left, rounded (Lua adds the page's place on
// the screen).
export type Rect = [number, number, number, number];

// The character's state, drawn as a casualty card: wounds marked on a body chart, the needs as meters, the rest as stamps.
export type HealthView = {
  parts: { id: "head" | "torso" | "armR" | "armL" | "groin" | "legR" | "legL"; label: string; wounds: number }[];
  bleed: { on: boolean; label: string; text: string }; // "Bleed", "0.12"
  meters: { id: "food" | "water" | "ko"; label: string; text: string; value: number; tone: Tone }[]; // value 0..100
  tags: { label: string; tone: Tone }[]; // infections, poison, drugs in effect
};

export type InventoryView = {
  revision?: number; // Lua waits for a frame of this view before showing the browser texture
  boxes: BoxView[]; // "side" and "bag" are absent when there is none
  health: HealthView;
  texts: Record<string, string>; // translations of UI_TEXTS, keyed by the same dotted keys
};

// Every fixed text of the page, by its dotted key (the key of data/lang/en.json, as `items.box.close` is in Lua). Lua sends
// `texts[key] = lang.text(key)` for this same list, and the page writes t("items.box.dragHint"): no English is a key. The
// English and the {curly} parts live in en.json (`{free} free of {room}`); the page fills each {name} in itself.
export const UI_TEXTS = [
  "items.box.freeOfRoom",
  "items.box.needsSpace",
  "items.box.full",
  "items.box.noDrop",
  "items.box.empty",
  "items.box.dragHint",
  "common.help.close",
] as const;
export type UiText = (typeof UI_TEXTS)[number];
