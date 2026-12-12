// The desktop preview of the HUD strip (http://localhost:5174/hud.html): the stand-in game with the strip at the
// right edge of the screen; hud.html?page is the page itself inside it. Nothing here ships.
import { mount } from "svelte";
import "../app.css";
import { runPage } from "../preview/frame";

const target = document.getElementById("app")!;
if (new URLSearchParams(location.search).has("page"))
  runPage(() => import("./HudRoot.svelte"), () => (window as unknown as { held?: { frames: number } }).held?.frames ?? 0);
else import("./Preview.svelte").then((m) => mount(m.default, { target }));
