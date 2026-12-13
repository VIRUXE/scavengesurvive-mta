// npm run build:game [page ...]: builds every page of scripts/pages.mjs (or only those named) into its resource's
// folder and lists the files in that resource's meta.xml.
import { execSync } from "node:child_process";
import { PAGES } from "./pages.mjs";

const pages = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(PAGES);
for (const page of pages) {
  const env = { ...process.env, WEB_PAGE: page };
  execSync("npx vite build -c vite.game.config.ts", { stdio: "inherit", env });
  execSync("node scripts/finish-game.mjs", { stdio: "inherit", env });
}
