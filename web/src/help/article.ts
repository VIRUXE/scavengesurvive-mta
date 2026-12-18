import { mount, unmount } from "svelte";
import KeyText from "../design/KeyText.svelte";
import { splitKeys } from "../design/keys";
import { fold } from "./book";

// The only HTML is compiled from repository Markdown, never a chat message, query or Lua string.
export function article(node: HTMLElement, options: { html: string; go: (target: string) => void }) {
  node.innerHTML = options.html;
  const caps: ReturnType<typeof mount>[] = [];
  // Handwritten articles use inline code for key names. Generated item tips use [F] in prose.
  const walker = document.createTreeWalker(node, NodeFilter.SHOW_TEXT);
  const keys = new Map<Node, string>();
  while (walker.nextNode()) {
    const child = walker.currentNode;
    const raw = child.textContent ?? "";
    const text = child.parentElement?.tagName === "CODE" && !raw.includes("[") ? "[" + raw + "]" : raw;
    if (text.includes("[") && splitKeys(text).some(p => "key" in p)) keys.set(child, text);
  }
  for (const [child, text] of keys) {
    const target = document.createElement("span");
    child.parentNode!.replaceChild(target, child);
    caps.push(mount(KeyText, { target, props: { text } }));
  }
  function follow(e: MouseEvent) {
    const a = (e.target as Element).closest("a[href]");
    if (!a) return;
    e.preventDefault();
    options.go(a.getAttribute("href")!.slice(1));
  }
  node.addEventListener("click", follow);
  return { destroy() {
    node.removeEventListener("click", follow);
    for (const cap of caps) unmount(cap);
  } };
}

export function findText(container: HTMLElement, query: string) {
  const nodes = container.querySelectorAll("tr, li, p, h2, h3");
  for (const part of [query, ...query.split(/\s+/)]) {
    for (const element of nodes) {
      if (!fold(element.textContent ?? "").includes(part)) continue;
      element.classList.add("found");
      element.scrollIntoView({ block: "center" });
      return;
    }
  }
}
