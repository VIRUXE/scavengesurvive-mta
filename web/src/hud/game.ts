// The entry built into the `hud` resource (one classic script, one stylesheet).
import { mount } from "svelte";
import "../app.css";
import HudRoot from "./HudRoot.svelte";

mount(HudRoot, { target: document.getElementById("app")! });
