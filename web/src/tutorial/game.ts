import { mount } from "svelte";
import "../app.css";
import TutorialRoot from "./TutorialRoot.svelte";

mount(TutorialRoot, { target: document.getElementById("app")! });
