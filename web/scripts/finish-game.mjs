// After the game build of a resource's page (WEB_PAGE, default items): writes web/index.html and lists every file of
// <resource>/web/ between the web:begin / web:end markers of its meta.xml
// (MTA serves a browser only the files its meta names).
import { readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { join, relative } from "node:path";
import { fileURLToPath } from "node:url";

const resource = fileURLToPath(new URL(`../../resources/[scavengesurvive]/${process.env.WEB_PAGE ?? "items"}`, import.meta.url));
const app = join(resource, "web");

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
  console.log(`${files.length} files in web/; no meta.xml yet`);
  process.exit(0);
}
const filled = xml.replace(/(<!-- web:begin -->)[\s\S]*?(\n[ \t]*<!-- web:end -->)/, (_, a, b) => a + files.map((f) => `\n    <file src="${f}" />`).join("") + b);
if (filled === xml && !xml.includes("web:begin")) throw new Error("meta.xml has no web:begin / app:end markers");
writeFileSync(meta, filled);
console.log(`${files.length} files of web/ listed in meta.xml`);
