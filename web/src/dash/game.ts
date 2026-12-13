// The entry built into the `hud` resource's dashboard page, hud/dash/ (one classic script, one stylesheet).
import { mount } from "svelte";
import DashRoot from "./DashRoot.svelte";

mount(DashRoot, { target: document.getElementById("app")! });
