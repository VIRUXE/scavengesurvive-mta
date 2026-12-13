// The desktop preview of the driver's dashboard (npx vite, then /dash.html): the stand-in game with the page placed
// as the game places it; dash.html?page is the page itself inside it. Nothing here ships.
//
// Every control can be set from the URL, so a headless screenshot is deterministic:
//   dash.html?design=sports&speed=140&rpm=0.7&fuel=0.5&glow=1&powered=1&engine=1&lights=1&screen=1920x1080&bare
// Numbers: speed rpm fuel volts glow pitch roll heading alt climb rotor gear heat freq quality spark join sway top
// vehicle. Flags (1/0): powered engine lights locked handbrake bulb armed radioOn tx throttle brake gearDown.
// Others: radio=<kind>|none, ign=key|empty|wires|forced, key=off|acc|start, tool=screwdriver|pick,
// lamps=bat,chk,lgt,dor,hbk,fuel, crank=<code> / stall=<code> (played once the page is ready), screen=WxH,
// world=backdrop (the photo backdrop instead of the dusk road), bare (no control panel), face=<radio family> (every
// design shows that radio face: classic standard sports cb marine air dispatch).
// From a script: window.mockDash.set({ speed: 80 }), .crank("OK"), .stall(), .layout(), .frames().
import { mount } from "svelte";
import { runPage } from "../preview/frame";

const target = document.getElementById("app")!;
if (new URLSearchParams(location.search).has("page"))
  runPage(() => import("./DashRoot.svelte"), () => (window as unknown as { dash?: { frames: number } }).dash?.frames ?? 0);
else import("./Preview.svelte").then((m) => mount(m.default, { target }));
