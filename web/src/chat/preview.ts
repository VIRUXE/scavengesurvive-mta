// The desktop preview of the chat directions (http://localhost:5174/chat.html): three looks over a stand-in game that
// plays a conversation. Nothing here ships; the look that is chosen becomes the chat resource's page.
import { mount } from "svelte";
import "../app.css";
import Preview from "./Preview.svelte";

mount(Preview, { target: document.getElementById("app")! });
