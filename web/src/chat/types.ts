// The chat's part of the contract between Lua (chat/client/webchat.lua) and the page: what a line is, what a command
// takes, and what the page is told when it opens. The messages themselves are in bridge/protocol.ts.
export type Channel = "local" | "global" | "radio" | "staff";
export type Line = {
  id: number;
  kind: Channel | "me" | "discord" | "notice" | "motd"; // me: a /me action nearby; notice: a line no player said (the game, a tip); motd: the message of the day
  name?: string;
  where?: string; // how it reached you, translated, in a word: "Near", "All", "107.50", "Staff", "Discord"
  far?: string; // how far away it was said: "8 m"
  text: string;
  parts?: { text: string; strong?: boolean; tone?: "warn" | "bad" }[]; // a notice with marked stretches; text is the whole of it
  tr?: { text: string; from: string }; // the line in the reader's language, and the language it was written in
  tone?: "warn" | "bad"; // a notice that warns or refuses
  note?: string; // written under one's own line in red pencil: it reached nobody
  weak?: boolean; // a radio line a weak signal dropped letters from
  time?: string; // when it arrived, written by the page
};
// One thing a command takes. A typed command is laid out as one box per parameter (the way Discord lays out a slash
// command): the box being filled says what it is for and, for a player or a fixed set of words, offers the choices.
export type Param = {
  name: string;
  about: string;
  kind?: "player" | "choice"; // what to offer: the players online, or `choices`
  choices?: string[];
  optional?: boolean;
  rest?: boolean; // the last box of a command that takes a sentence: spaces stay in it
  secret?: boolean; // a password: never shown, never recalled
};
export type Command = { name: string; about: string; params?: Param[]; staff?: boolean };

// What the chat shows besides its lines. Sent whole on "open" and on every "update".
export type ChatView = {
  unit: number; // the root font size over 16 px: the screen's size, which the page cannot see from its own corner
  channel: Channel; // where a plain line goes
  channels: { id: Channel; label: string; hint: string }[]; // the ones this player can write to; translated
  commands: Command[]; // the commands this player can use now; texts translated
  lines: Line[]; // the last lines, for a page that has just (re)loaded; ignored by a page that already has lines
  texts: Record<string, string>; // translations of CHAT_TEXTS, keyed by the same dotted keys
};
// Every fixed text of the page, by its dotted key (data/lang/en.json). Lua sends `texts[key] = lang.text(key)` for this list.
export const CHAT_TEXTS = ["chat.page.optional", "chat.page.tab"] as const;
export type ChatText = (typeof CHAT_TEXTS)[number];
