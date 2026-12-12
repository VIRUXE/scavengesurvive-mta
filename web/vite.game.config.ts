// The build that ships in a resource (<resource>/web/): one classic script and one stylesheet (every file MTA serves is a
// separate slow request and must be listed in meta.xml), for the oldest browser MTA 1.6 carries (Chromium 109). Each
// resource that owns a page has an entry here; WEB_PAGE picks it (npm run build:game builds them all).
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite";
import { svelte } from "@sveltejs/vite-plugin-svelte";

const PAGES: Record<string, string> = { items: "src/game.ts", chat: "src/chat/game.ts", hud: "src/hud/game.ts", ui: "src/notes/game.ts" };
const page = process.env.WEB_PAGE ?? "items";
if (!PAGES[page]) throw new Error(`no web page for the resource "${page}"`);

export default defineConfig({
  plugins: [svelte()],
  define: { __GAME__: "true", "process.env.NODE_ENV": '"production"' },
  publicDir: false,
  build: {
    target: "chrome109",
    outDir: fileURLToPath(new URL(`../resources/[scavengesurvive]/${page}/web`, import.meta.url)),
    emptyOutDir: false,
    cssCodeSplit: false,
    lib: { entry: PAGES[page], formats: ["iife"], name: "webuiApp", fileName: () => "app.js", cssFileName: "app" },
  },
});
