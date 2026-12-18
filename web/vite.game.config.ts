// The build that ships in a resource (<resource>/web/, or another folder of it): one classic script and one stylesheet
// (every file MTA serves is a separate slow request and must be listed in meta.xml), for the oldest browser MTA 1.6
// carries (Chromium 109). Each page has an entry in scripts/pages.mjs; WEB_PAGE picks it (npm run build:game builds
// them all).
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite";
import { svelte } from "@sveltejs/vite-plugin-svelte";
import { pageOf } from "./scripts/pages.mjs";
import { wiki } from "./scripts/wiki.mjs";

const page = pageOf();

export default defineConfig({
  plugins: [svelte(), wiki()],
  define: { __GAME__: "true", "process.env.NODE_ENV": '"production"' },
  publicDir: false,
  build: {
    target: "chrome109",
    outDir: fileURLToPath(new URL(`../resources/[scavengesurvive]/${page.resource}/${page.folder}`, import.meta.url)),
    emptyOutDir: false,
    cssCodeSplit: false,
    lib: { entry: page.entry, formats: ["iife"], name: "webuiApp", fileName: () => "app.js", cssFileName: "app" },
  },
});
