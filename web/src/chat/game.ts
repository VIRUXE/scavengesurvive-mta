// The entry built into the `chat` resource (one classic script, one stylesheet).
import { mount } from "svelte";
import "../app.css";
import ChatRoot from "./ChatRoot.svelte";

mount(ChatRoot, { target: document.getElementById("app")! });
