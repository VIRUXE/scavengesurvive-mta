// After the game build of a page (WEB_PAGE, default items; scripts/pages.mjs): writes index.html into its folder
// (<resource>/web/ for most) and lists every file of that folder between the page's markers in the resource's meta.xml
// (web:begin / web:end for most; MTA serves a browser only the files its meta names).
import { readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { join, relative } from "node:path";
import { fileURLToPath } from "node:url";
import { pageOf } from "./pages.mjs";

const page = pageOf();
const resource = fileURLToPath(new URL(`../../resources/[scavengesurvive]/${page.resource}`, import.meta.url));
const app = join(resource, page.folder);

writeFileSync(
  join(app, "index.html"),
  `<!doctype html>
<html>
  <head>
    <meta charset="utf-8" />
    <link rel="stylesheet" href="app.css" />
  </head>
  <body>
    <div id="app"></div>
    <script src="app.js"></script>
  </body>
</html>
`,
);

const walk = (dir) => readdirSync(dir).flatMap((n) => (statSync(join(dir, n)).isDirectory() ? walk(join(dir, n)) : [join(dir, n)]));
const files = walk(app).map((f) => relative(resource, f).replaceAll("\\", "/")).sort();
const meta = join(resource, "meta.xml");
let xml;
try {
  xml = readFileSync(meta, "utf8");
} catch {
  console.log(`${files.length} files in ${page.folder}/; no meta.xml yet`);
  process.exit(0);
}
const markers = new RegExp(`(<!-- ${page.marker}:begin -->)[\\s\\S]*?(\\n[ \\t]*<!-- ${page.marker}:end -->)`);
const filled = xml.replace(markers, (_, a, b) => a + files.map((f) => `\n    <file src="${f}" />`).join("") + b);
if (filled === xml && !xml.includes(`${page.marker}:begin`)) throw new Error(`meta.xml has no ${page.marker}:begin / ${page.marker}:end markers`);
writeFileSync(meta, filled);
console.log(`${files.length} files of ${page.folder}/ listed in meta.xml`);
