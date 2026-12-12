// The entry built into the `items` resource (one classic script, one stylesheet).
import { mount } from "svelte";
import "./app.css";
import Root from "./Root.svelte";

mount(Root, { target: document.getElementById("app")! });
