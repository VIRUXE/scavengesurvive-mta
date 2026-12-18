// Every page the game build makes (vite.game.config.ts, finish-game.mjs, build-game.mjs): its entry, the resource that
// ships it, the folder inside that resource, and the name of the markers in the resource's meta.xml between which its
// files are listed (<!-- web:begin --> ... <!-- web:end -->). A resource may own more than one page, each in a folder
// of its own (the hud resource's HUD strip in web/, its driver's dashboard in dash/).
export const PAGES = {
  tutorial: { entry: "src/tutorial/game.ts", resource: "tutorial", folder: "web", marker: "web" },
  items: { entry: "src/game.ts", resource: "items", folder: "web", marker: "web" },
  help: { entry: "src/help/game.ts", resource: "chat", folder: "help", marker: "help" },
  chat: { entry: "src/chat/game.ts", resource: "chat", folder: "web", marker: "web" },
  hud: { entry: "src/hud/game.ts", resource: "hud", folder: "web", marker: "web" },
  ui: { entry: "src/notes/game.ts", resource: "ui", folder: "web", marker: "web" },
  dash: { entry: "src/dash/game.ts", resource: "hud", folder: "dash", marker: "dash" },
};

/** The page WEB_PAGE names (default items), or an error for one that does not exist. */
export function pageOf(name = process.env.WEB_PAGE ?? "items") {
  const page = PAGES[name];
  if (!page) throw new Error(`no web page "${name}"`);
  return page;
}
