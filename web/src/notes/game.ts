// The entry built into the `ui` resource (one classic script, one stylesheet): the notes band.
import { mount } from "svelte";
import "../app.css";
import NotesRoot from "./NotesRoot.svelte";

mount(NotesRoot, { target: document.getElementById("app")! });
