import { createReadStream, existsSync } from "node:fs";
import { join, normalize } from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig, type Plugin } from "vite";
import { svelte } from "@sveltejs/vite-plugin-svelte";
import { wiki } from "./scripts/wiki.mjs";
import { execFileSync } from "node:child_process";

const luaPreview = (name: "help" | "tutorial"): Plugin => ({
  name: `${name}-preview`,
  configureServer(server) {
    server.middlewares.use(`/${name}-preview`, (req, res) => {
      const code = new URL(req.url ?? "/", "http://localhost").searchParams.get("lang") ?? "";
      const cwd = fileURLToPath(new URL("../", import.meta.url));
      const lua = join(cwd, process.platform === "win32" ? ".lua/bin/lua.exe" : ".lua/bin/lua");
      res.setHeader("Content-Type", "application/json");
      res.end(execFileSync(existsSync(lua) ? lua : "lua", [`web/scripts/mock-${name}.lua`, /^[a-z]{2,4}$/.test(code) ? code : "en"], { cwd }));
    });
  },
});

// the desktop preview reads the item models straight from the resource, where tools/ui_models.py writes them
const MODELS = fileURLToPath(new URL("../resources/[scavengesurvive]/items/web/models", import.meta.url));
const models = (): Plugin => ({
  name: "item-models",
  configureServer(server) {
    server.middlewares.use("/models", (req, res, next) => {
      const file = normalize(join(MODELS, decodeURIComponent((req.url ?? "").split("?")[0])));
      if (!file.startsWith(MODELS) || !existsSync(file)) return next();
      res.setHeader("Content-Type", file.endsWith(".json") ? "application/json" : "model/gltf-binary");
      createReadStream(file).pipe(res);
    });
  },
});

export default defineConfig({
  base: "./",
  plugins: [svelte(), models(), wiki(), luaPreview("help"), luaPreview("tutorial")],
  define: { __GAME__: "false" },
  server: { port: 5174, strictPort: true },
  build: { target: "chrome109" },
});
