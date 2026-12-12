// The desktop preview of the notes band (http://localhost:5174/notes.html): the stand-in game with the band at the
// bottom centre of the screen; notes.html?page is the page itself inside it. Nothing here ships.
import { mount } from "svelte";
import "../app.css";
import { runPage } from "../preview/frame";

const target = document.getElementById("app")!;
if (new URLSearchParams(location.search).has("page")) runPage(() => import("./NotesRoot.svelte"));
else import("./Preview.svelte").then((m) => mount(m.default, { target }));
