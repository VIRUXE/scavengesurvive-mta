import { HeldRender } from "../design/held";

// One WebGL context for the entire book. Copy each still before rendering the next model.
// If WebGL or cross-resource fetching is unavailable the paper links still work.
let renderer: HeldRender | undefined;
const source = document.createElement("canvas");
let pending = Promise.resolve();
export function sketch(canvas: HTMLCanvasElement, name: string) {
  let cancelled = false;
  pending = pending.then(async () => {
    if (cancelled) return;
    renderer ??= new HeldRender(source);
    renderer.resize(336, 202);
    if (!await renderer.show(name) || cancelled) return;
    canvas.width = source.width;
    canvas.height = source.height;
    canvas.getContext("2d")?.drawImage(source, 0, 0);
    canvas.hidden = false;
  }).catch(() => {});
  return { destroy() { cancelled = true; } };
}
