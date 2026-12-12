import { createReadStream, existsSync } from "node:fs";
import { join, normalize } from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig, type Plugin } from "vite";
import { svelte } from "@sveltejs/vite-plugin-svelte";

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
  plugins: [svelte(), models()],
  define: { __GAME__: "false" },
  server: { port: 5174, strictPort: true },
  build: { target: "chrome109" },
});
