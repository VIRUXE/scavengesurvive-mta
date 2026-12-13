// The conversation the preview plays: every kind of line the chat carries today (nearby, everyone, radio with a weak
// signal, staff, /me, Discord, translations, the message of the day, the game's own notices, tips, refusals).
import type { ChatText, Command, Line } from "./types";

// What data/lang/en.json says for each of the page's keys (CHAT_TEXTS); the game sends the player's language instead.
const TEXTS_EN: Record<ChatText, string> = { "chat.page.optional": "optional", "chat.page.tab": "Tab" };
export const text = (key: string) => TEXTS_EN[key as ChatText] ?? key;

type Draft = Omit<Line, "id" | "time"> & { wait: number; trAfter?: boolean };

export const SCRIPT: Draft[] = [
  { wait: 400, kind: "motd", text: "Double loot weekend until Sunday night. Report cheaters with /report, not in global." },
  { wait: 600, kind: "notice", text: "Recent chat from everyone:" },
  { wait: 300, kind: "global", name: "Kaija", text: "anyone near Blueberry? trading 9mm for a spanner" },
  { wait: 1400, kind: "notice", text: "Dmitri_K has joined (Русский)" },
  { wait: 1800, kind: "local", name: "Mako", where: "6 m", text: "don't shoot, I'm just passing through" },
  { wait: 2200, kind: "me", name: "Mako", where: "6 m", text: "raises both hands slowly" },
  { wait: 2400, kind: "global", name: "Dmitri_K", text: "кто-нибудь видел сброс припасов?", tr: { text: "has anyone seen the supply drop?", from: "Russian" }, trAfter: true },
  { wait: 2600, kind: "radio", name: "Rook", where: "107.50", text: "two of them on the ridge north of the farm, stay low" },
  { wait: 2100, kind: "radio", name: "Vex", where: "107.50", text: "c py th t, mo ing ar und the b rn", weak: true },
  { wait: 2500, kind: "notice", tone: "warn", text: "A supply drop is coming down near Palomino Creek." },
  { wait: 2300, kind: "global", name: "Tiago", text: "alguém tem uma lata de gasolina? o meu Sadler ficou sem nada", tr: { text: "does anyone have a petrol can? my Sadler ran dry", from: "Portuguese" }, trAfter: true },
  { wait: 2000, kind: "discord", name: "nightowl", where: "Discord", text: "server feels busy tonight, logging in after dinner" },
  { wait: 2600, kind: "local", name: "Mako", where: "9 m", text: "there's a bag in that shed if you need one, I already have mine" },
  { wait: 2400, kind: "global", name: "Yusuf", text: "هل يوجد أحد قرب المطار؟", tr: { text: "is anyone near the airport?", from: "Arabic" }, trAfter: true },
  { wait: 2200, kind: "staff", name: "Wren", where: "Staff", text: "report 214 handled, he was desynced not cheating" },
  { wait: 2600, kind: "notice", text: "Tip: hold F on a bag or a box to pick it up with everything inside. A tap opens it." },
  { wait: 2300, kind: "global", name: "Kaija", text: "Tiago I have half a can, meet at the Blueberry pump, and bring something to eat because I have been living on crisps for two days" },
  { wait: 2500, kind: "notice", tone: "bad", text: "You are muted for 30 seconds: chat flooding." },
  { wait: 2600, kind: "local", name: "Stranger", where: "31 m", text: "HEY! you by the truck!" },
];

const message = (about: string, optional = true) => [{ name: "message", about, rest: true, optional }];
const player = (about: string) => ({ name: "player", about, kind: "player" as const });
const reason = { name: "reason", about: "Why, in a few words", rest: true };

export const PLAYERS = ["Kaija", "Mako", "Dmitri_K", "Rook", "Vex", "Tiago", "Yusuf", "Wren", "Stranger"];

export const COMMANDS: Command[] = [
  { name: "l", about: "talk to players near you", params: message("What to say nearby; leave it empty to keep talking nearby") },
  { name: "g", about: "talk to everyone", params: message("What to say to everyone; leave it empty to keep talking to everyone") },
  { name: "r", about: "talk on your radio", params: message("What to say on the radio; leave it empty to keep talking on it") },
  { name: "me", about: "show an action to players near you", params: message("What you do, as others read it: raises both hands", false) },
  { name: "quiet", about: "hide or show the chat from everyone" },
  { name: "help", about: "the basics, in a few minutes" },
  { name: "recipes", about: "every crafting recipe" },
  { name: "report", about: "report a player to the staff", params: [{ ...player("Who broke the rules"), choices: ["near", "killer"] }, reason] },
  { name: "bug", about: "report a bug, follow your reports", params: [{ name: "what happened", about: "Stand where it happens: your position is sent too", rest: true, optional: true }] },
  { name: "lang", about: "change your language", params: [{ name: "language", about: "The language the game and other players' chat are shown in", kind: "choice", choices: ["en", "pt", "ptbr", "es", "fr", "ru", "cs", "ro", "lv", "sr", "bhs", "id", "ary"], optional: true }] },
  { name: "lock", about: "lock or unlock the car you sit in" },
  { name: "radio", about: "open the radio", params: [{ name: "power", about: "Switch it on or off without opening it", kind: "choice", choices: ["on", "off"], optional: true }] },
  { name: "freq", about: "tune your radio", params: [{ name: "frequency", about: "87.5 to 108.0; players on the same one hear you" }] },
  { name: "rules", about: "the server rules" },
  { name: "admins", about: "who the staff are" },
  { name: "tooltips", about: "turn the tips off or on" },
  { name: "dropall", about: "drop everything you carry and give up" },
  { name: "duty", about: "go on or off staff duty", staff: true },
  { name: "goto", about: "go to a player", staff: true, params: [player("Who to go to")] },
  { name: "kick", about: "remove a player from the server", staff: true, params: [player("Who to remove"), reason] },
  { name: "mute", about: "stop a player talking", staff: true, params: [player("Who to mute"), { name: "seconds", about: "For how long", kind: "choice", choices: ["60", "300", "3600", "forever"] }, { ...reason, optional: true }] },
  { name: "spec", about: "watch a player", staff: true, params: [{ ...player("Who to watch"), choices: ["next", "prev", "off"] }] },
  { name: "veh", about: "Alone: the vehicle manager window. With a name or model: spawn it. With an action: control a vehicle", staff: true, params: [
    { name: "name or model", about: "Alone: the vehicle manager window. With a name or model: spawn it. With an action: control a vehicle", optional: true },
    { name: "option", about: "Alone: the vehicle manager window. With a name or model: spawn it. With an action: control a vehicle", kind: "choice", choices: ["get", "goto", "enter", "owner", "delete", "respawn", "lock", "unlock", "removekey", "destroy"], optional: true },
    { name: "id", about: "Alone: the vehicle manager window. With a name or model: spawn it. With an action: control a vehicle", optional: true },
  ] },
];
