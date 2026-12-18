// Compile the same files as tools/wiki_site.py. Only local article and section links are live in CEF.
import { readFileSync, readdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { gzipSync } from "node:zlib";
import MarkdownIt from "markdown-it";

const root = new URL("../../wiki/", import.meta.url);
const models = new URL("../../resources/[scavengesurvive]/items/web/models/index.json", import.meta.url);
const maps = new URL("../../docs/images/map/", import.meta.url);
const read = url => readFileSync(url, "utf8").replaceAll("\r\n", "\n");

function renderer(ids) {
  const md = new MarkdownIt({ html: false });
  md.renderer.rules.image = () => "";
  md.renderer.rules.link_open = (tokens, i) => {
    const [id, fragment] = tokens[i].attrGet("href").split("#");
    const slug = id.replace(/\.md$/, "");
    if (slug && !ids.has(slug)) return "<a>";
    return '<a href="#' + md.utils.escapeHtml(slug + (fragment ? "#" + fragment : "")) + '">';
  };
  // Keep MkDocs' explicit Portuguese anchors and the corresponding English heading slugs.
  md.renderer.rules.heading_open = (tokens, i, options, env) => {
    const text = tokens[i + 1];
    const explicit = text.content.match(/ \{#([\w-]+)\}$/);
    const id = explicit?.[1] ?? text.content.toLowerCase().replace(/[^\w\s-]/g, "").trim().replace(/\s+/g, "-");
    if (explicit) {
      const last = text.children.at(-1);
      last.content = last.content.replace(explicit[0], "");
    }
    if (tokens[i].tag === "h2") env.sections.push({ id, title: text.content.replace(/ \{#.*\}$/, "").replace(/[`*]/g, "") });
    return "<" + tokens[i].tag + ' id="' + id + '">';
  };
  return md;
}

export function compileWiki(watch = () => {}) {
  const files = readdirSync(root).filter(f => !f.startsWith("_") && f.endsWith(".md")).sort();
  const ids = new Set(files.filter(f => !f.endsWith(".pt.md")).map(f => f.slice(0, -3)));
  const md = renderer(ids);
  const byModel = new Map(Object.entries(JSON.parse(read(models)).items).map(([name, id]) => [id, name]));
  watch(fileURLToPath(models));
  const pages = { en: {}, pt: {} };
  for (const file of files) {
    const url = new URL(file, root);
    watch(fileURLToPath(url));
    const raw = read(url);
    const lang = file.endsWith(".pt.md") ? "pt" : "en";
    const id = file.replace(/(?:\.pt)?\.md$/, "");
    const title = raw.match(/^# (.+)$/m)?.[1];
    if (!title || !ids.has(id)) throw new Error("Missing title or English page: " + file);
    const model = raw.match(/^# .+\n<!-- generated [^\n]+\n\s*!\[.*?\]\(images\/items\/(\d+)_/);
    const layers = Array.from(raw.matchAll(/<button data-layer="(\w+)" data-src="images\/map\/\1.png" data-caption="([^"]+)">([^<]+)<\/button>/g),
      ([, id, caption, title]) => ({ id, caption, title }));
    const body = raw.replace(/^# .+$/m, "")
      .replace(/<!--[\s\S]*?-->/g, "")
      .replace(/^<a [^\n]*<img src="images\/map\/(\w+)\.png" alt="([^"]+)"><\/a>/gm, "[$2](World-and-Zones#map-$1)")
      .replace(/^<(?:a |button |div |\/div>).*$/gm, "") // site-only map, lightboxes
      // Omit the picture column only in tables with a blank first heading.
      .replace(/^\|  \|.*(?:\n\|.*)+/gm, table => table.replace(/^\|[^|]*\|/gm, "|"));
    const sections = [];
    const html = md.render(body, { sections });
    pages[lang][id] = { title, html, sections, layers: layers.length ? layers : undefined, model: model ? byModel.get(model[1]) : undefined };
  }
  for (const id of ids) pages.pt[id] ??= pages.en[id];
  return pages;
}

export function wiki() {
  return {
    name: "field-guide",
    configureServer(server) {
      server.middlewares.use("/maps", (req, res, next) => {
        const file = req.url?.match(/^\/(\w+\.png)$/)?.[1];
        if (!file) return next();
        res.setHeader("Content-Type", "image/png");
        res.end(readFileSync(new URL(file, maps)));
      });
    },
    resolveId(id) { if (id === "virtual:wiki") return "\0" + id; },
    load(id) {
      if (id !== "\0virtual:wiki") return;
      const pages = compileWiki(path => this.addWatchFile(path));
      if (!this.meta.watchMode) {
        for (const { id } of pages.en["World-and-Zones"].layers) {
          const file = id + ".png";
          this.emitFile({ type: "asset", fileName: "maps/" + file, source: readFileSync(new URL(file, maps)) });
        }
      }
      const pack = lang => gzipSync(JSON.stringify(pages[lang]), { level: 9 }).toString("base64");
      return "export default " + JSON.stringify({ en: pack("en"), pt: pack("pt") });
    },
  };
}
