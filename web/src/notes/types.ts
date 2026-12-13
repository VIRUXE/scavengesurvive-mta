// The notes band's part of the contract between Lua (the ui resource: ui/client/webnotes.lua behind the unchanged
// exports toast, actionTextShow/Hide, tipShow/Hide, progressStart/Cancel) and the page (web/src/notes, built into
// ui/web/): the band at the bottom centre of the screen with the action text, the help tip and the progress strip.
// Lua makes the band 40rem x 24rem; the page fills whatever height it is given and stacks from its bottom edge.
// The messages themselves are in bridge/protocol.ts.
//
// The page is passive: it is opened once ("open") and sent the view again ("update") only when the unit or the
// language changes. It never sends an action. What it shows comes as events, and the page itself times how long each
// stays (`ms`); Lua does not send a "hidden" when a timed one runs out. Each kind shows one at a time: a new "text"
// replaces the text showing, a new "tip" the tip, a new "progress" the progress, each restarting its time.
//
// Every text arrives translated (lang in Lua); the page translates nothing.
//
// Lua's JSON writer drops nil and writes an empty table the same way whether it is a list or a map (as [] or {}), so
// the page's tidy() (as ChatRoot.svelte does) normalises every message:
//   - texts may arrive as [] instead of {}, or missing (-> {});
//   - every optional (?) field below may arrive missing; footer and label may also arrive as "" (-> absent);
//   - the empty events (textHidden, tipHidden, progressCancelled) carry {} which may arrive as [];
//   - ms may arrive as a string or negative: a number, at least 0 (progress: at least 1).

// What the band is told besides its events. Sent whole on "open" and on every "update".
export type NotesView = {
  unit: number; // the root font size over 16 px: the screen's size, which the page cannot see from its band (as ChatView.unit)
  texts: Record<string, string>; // translations of NOTES_TEXTS, keyed by the same dotted keys; may arrive as [] or missing
  // rem: Lua raises the notes by it when the driver's dashboard is tall (the page lifts everything it stacks from its
  // bottom edge by this much; Lua caps it at 8, which the 24rem band leaves room for with a tip, a three-line text
  // and a progress strip all showing). May arrive missing or as a string (-> a number, at least 0; default 0).
  lift: number;
};

// Events on screen "notes" (protocol.ts):
// "text": the action text, a paper note ("Equipped", "Trunk locked", "Battery 40%"); "\n" in it starts a new line
//   (the padlock help, the lug nut title and count). ms 0 keeps it until
//   "textHidden" or the next "text". tone "bad": written in red (a refusal: the armour placing spot is refused).
export type NotesTextEvent = { text: string; ms: number; tone?: "bad" };
// "tip": the help tip, a larger note; footer is a line under it in soft ink ("Type /tooltips to turn these off").
//   ms 0 keeps it until "tipHidden" or the next "tip".
export type NotesTipEvent = { text: string; footer?: string; ms: number };
// "progress": a hold action is running for ms (the server times it; the page runs the shading for ms as one CSS
//   transition and lets the strip go when it is full). label: what is being done, when the caller gives one.
export type NotesProgressEvent = { label?: string; ms: number };

// Every fixed text of the page, by its dotted key (data/lang/en.json). Lua sends `texts[key] = lang.text(key)` for this
// same list and the page asks for t(key). Add a key here and to the Lua side's list together (and to en.json).
export const NOTES_TEXTS = [] as const;
