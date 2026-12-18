import { mount } from "svelte";
import "../app.css";
import { runPage } from "../preview/frame";

if (new URLSearchParams(location.search).has("page"))
  runPage(() => import("./TutorialRoot.svelte"));
else import("./Preview.svelte").then((m) => mount(m.default, { target: document.getElementById("app")! }));
