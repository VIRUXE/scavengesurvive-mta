// npm run build:game [resource ...]: builds the page of every resource that owns one (or only those named) into its
// web/ folder and lists the files in its meta.xml.
import { execSync } from "node:child_process";

const pages = process.argv.slice(2).length ? process.argv.slice(2) : ["items", "chat", "hud", "ui"];
for (const page of pages) {
  const env = { ...process.env, WEB_PAGE: page };
  execSync("npx vite build -c vite.game.config.ts", { stdio: "inherit", env });
  execSync("node scripts/finish-game.mjs", { stdio: "inherit", env });
}
