import packs from "virtual:wiki";
import type { Book, Language, Topic } from "./types";

// These are links, never article text. First the deeper reading, then the things laid out beside the steps.
export const related: Record<string, string[]> = {
  start: ["Getting-Started", "Phat-Chips", "Apple-Juice", "Medkit"],
  keys: ["Controls"],
  tutorial: ["Getting-Started#the-tutorial-room", "Petrol-Can", "Tyre-Wrench", "Screwdriver"],
  alive: ["Bleeding-and-Wounds", "Medkit", "Antiseptic-Bandage", "Pills"],
  food: ["Food-and-Drink", "Campfire", "Fishing-Rod", "Seeds"],
  items: ["Inventory", "Backpack", "Flashlight", "Combat-Knife"],
  weapons: ["Firearms", "M9", "9mm-Rounds-Ammo9mm", "AK47"],
  cars: ["Vehicles", "Car-Battery", "Spanner", "Petrol-Can"],
  craft: ["Combining", "Wood-Log", "Lighter", "Campfire"],
  build: ["Defences", "Hammer", "Keypad", "Crowbar"],
  death: ["Death"],
  ranking: ["Skills"],
  talk: ["Chat", "Field-Radio", "Tool-Battery"],
  commands: ["Commands"],
};

const cache: Partial<Record<Language, Promise<Book>>> = {};
export function unpack(lang: Language): Promise<Book> {
  return cache[lang] ??= (async () => {
    const bytes = Uint8Array.from(atob(packs[lang]), c => c.charCodeAt(0));
    const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"));
    return new Response(stream).json();
  })();
}

export const fold = (s: string) => s.toLowerCase().normalize("NFD").replace(/\p{M}/gu, "").trim();
export type Entry = { id: string; title: string; body: string; text: string; name: string; wiki: boolean };

export function contents(topics: Topic[], book: Book) {
  const entries: Entry[] = topics.map(t => {
    const text = [...(t.steps ?? []), ...(t.rows?.flat() ?? []), t.tip, t.warn].join(" ").trim();
    return { id: t.id, title: t.title, name: fold(t.title), wiki: false, text, body: fold(text) };
  });
  // Follow the wiki's own table of contents, then file all other pages alphabetically.
  const order = new Set(["Home"]);
  for (const m of book.Home?.html.matchAll(/href="#([\w-]+)"/g) ?? []) order.add(m[1]);
  for (const id of Object.keys(book).sort((a, b) => book[a].title.localeCompare(book[b].title))) order.add(id);
  for (const id of order) {
    const page = book[id];
    if (!page) continue;
    const text = page.html.replace(/<[^>]*>/g, " ").replaceAll("&amp;", "&").replaceAll("&lt;", "<").replaceAll("&gt;", ">").replace(/\s+/g, " ").trim();
    entries.push({ id, title: page.title, name: fold(page.title), wiki: true, text, body: fold(text + " " + id.replaceAll("-", " ")) });
  }
  return entries;
}

export function excerpt(e: Entry, query: string) {
  if (e.name.includes(query)) return "";
  const at = e.body.indexOf(query);
  if (at < 0 || at >= e.text.length) return "";
  const start = Math.max(0, at - 24);
  const end = at + query.length + 39;
  return (start ? "…" : "") + e.text.slice(start, end) + (end < e.text.length ? "…" : "");
}

export function search(entries: Entry[], query: string) {
  const terms = query.split(/\s+/);
  function score(e: Entry) {
    if (e.id === "commands" && query.startsWith("/") && e.body.includes(query)) return -1;
    if (e.name === query) return 0;
    if (e.name.startsWith(query)) return 1;
    if (e.name.includes(query)) return 2;
    if (terms.every(term => e.name.includes(term))) return 3;
    if (e.body.includes(query)) return 4;
    return 5;
  }
  return entries.filter(e => terms.every(term => e.name.includes(term) || e.body.includes(term)))
    .sort((a, b) => score(a) - score(b));
}
