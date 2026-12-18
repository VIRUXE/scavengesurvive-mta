// Compare the actual payload in the committed game bundle, regardless of zlib version.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { gunzipSync } from "node:zlib";
import { compileWiki } from "./wiki.mjs";

const chat = new URL("../../resources/[scavengesurvive]/chat/", import.meta.url);
const game = readFileSync(new URL("help/app.js", chat), "utf8");
const meta = readFileSync(new URL("meta.xml", chat), "utf8");
const pages = compileWiki();
const packed = Array.from(game.matchAll(/["'](H4sI[A-Za-z0-9+/=]+)["']/g),
  ([, data]) => gunzipSync(Buffer.from(data, "base64")).toString("utf8"));
for (const [language, book] of Object.entries(pages)) {
  assert(packed.includes(JSON.stringify(book)), language + " wiki is stale. Run npm run build:game -- help");
  const layers = book["World-and-Zones"].layers.map(l => l.id);
  for (const [id, page] of Object.entries(book)) {
    assert(!/<(?:script|iframe|img)\b|href="(?!#)|\|:--/.test(page.html), "Invalid offline markup in " + id);
    for (const [, slug, fragment] of page.html.matchAll(/href="#([^"#]*)(?:#([^"]+))?"/g)) {
      const target = book[slug || id];
      assert(target, id + " links to missing " + slug);
      if (fragment?.startsWith("map-")) assert(layers.includes(fragment.slice(4)), fragment);
      else if (fragment) assert(target.html.includes('id="' + fragment + '"'), id + ": missing section " + fragment);
    }
  }
  for (const layer of layers) {
    const file = "maps/" + layer + ".png";
    assert(meta.includes('src="help/' + file + '"'), "Map missing from meta.xml: " + layer);
    const source = readFileSync(new URL("../../docs/images/map/" + layer + ".png", import.meta.url));
    assert(source.equals(readFileSync(new URL("help/" + file, chat))), "Stale map: " + layer);
  }
  console.log(language, Object.keys(book).length, "pages and", layers.length, "map layers match the shipped guide");
}
