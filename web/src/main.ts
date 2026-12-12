import { mount } from "svelte";
import "./app.css";

// the desktop preview: #art shows the first prototype (item art in three looks), anything else the interface itself
const target = document.getElementById("app")!;
if (location.hash === "#art") import("./proto/App.svelte").then((m) => mount(m.default, { target }));
else import("./Root.svelte").then((m) => mount(m.default, { target }));
