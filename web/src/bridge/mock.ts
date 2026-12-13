// A stand-in for the game, for the desktop preview only: it keeps an inventory, answers the page's requests after a
// short delay the way the server would (moves, refusals, swaps), and sends the same messages Lua sends.
import { type UiText, type BoxView, type FromPage, type InventoryView, type ItemView, type ToPage } from "./protocol";

type Thing = { id: number; uname: string; name: string; size: number; detail?: string; tip?: string };
type Box = { id: string; kind: BoxView["kind"]; title: string; room: number | null; things: Thing[]; takeOnly?: boolean; empty?: string; surface?: string };
// What data/lang/en.json says for each of the page's keys (UI_TEXTS); the game sends the player's language instead.
const UI_TEXTS_EN: Record<UiText, string> = {
  "items.box.freeOfRoom": "{free} free of {room}",
  "items.box.needsSpace": "Needs {size}, only {free} free",
  "items.box.full": "{title} is full",
  "items.box.noDrop": "Nothing can be put in here",
  "items.box.empty": "Nothing here",
  "items.box.dragHint": "Drag to move. Double click for the first action. Right click for all of them.",
  "common.help.close": "Close",
};
const q = new URLSearchParams(location.search); // ?ground=sand&bag=leather&side=plywood picks the surfaces to look at

const T = (id: number, uname: string, name: string, size: number, detail?: string, tip?: string): Thing => ({ id, uname, name, size, detail, tip });
const WEARS: Record<string, string> = { MotoHelmet: "gear:head", GasMask: "gear:face", Backpack: "gear:back" };
const BULKY = new Set(["Chainsaw", "WheelOffroad", "FieldRadio"]);

export function attach(deliver: (msgs: ToPage[]) => void) {
  const boxes: Box[] = [
    { id: "gear:head", kind: "gear", title: "Head", room: null, things: [] },
    { id: "gear:face", kind: "gear", title: "Face", room: null, things: [T(40, "GasMask", "Gas Mask", 1, "filter 80%")] },
    { id: "gear:torso", kind: "gear", title: "Torso", room: null, things: [] },
    { id: "gear:back", kind: "gear", title: "Back", room: null, things: [T(41, "Backpack", "Backpack", 4)] },
    { id: "gear:holster", kind: "gear", title: "Holster", room: null, things: [T(42, "M9Pistol", "M9", 1, "9 rounds")] },
    {
      id: "ground", kind: "ground", surface: "ground:" + (q.get("ground") ?? "dirt"), title: "On the ground", room: null, empty: "Nothing within reach",
      things: [T(1, "AK47Rifle", "AK-47", 5, "empty", "An assault rifle. Takes 7.62 rounds."), T(2, "GasCan", "Petrol Can", 3, "half full"), T(3, "Pizza", "Pizza", 2), T(4, "Flashlight", "Flashlight", 2), T(5, "Spanner", "Spanner", 1), T(6, "Chainsaw", "Chainsaw", 5), T(7, "Battery", "Car Battery", 2), T(8, "MotoHelmet", "Motorcycle Helmet", 1)],
    },
    { id: "hand", kind: "hand", title: "In your hand", room: null, empty: "Your hand is empty", things: [T(10, "Wrench", "Tyre Wrench", 2, undefined, "Takes the wheels off a vehicle. Stand at a wheel and hold [F].")] },
    { id: "pockets", kind: "pockets", title: "Pockets", room: 6, things: [T(20, "Bandage", "Dirty Bandage", 2), T(21, "Pills", "Pills", 1), T(22, "Key", "Key", 1, "Sadler"), T(23, "Screwdriver", "Screwdriver", 1)] },
    { id: "bag", kind: "bag", surface: q.get("bag") ?? "ripstop", title: "Backpack", room: 11, things: [T(30, "Medkit", "Medkit", 1), T(31, "Bottle", "Bottle", 1, "full"), T(32, "CanDrink", "Can", 1), T(33, "Hammer", "Hammer", 2), T(34, "Knife", "Combat Knife", 1)] },
    { id: "side", kind: "side", surface: q.get("side") ?? "bed", title: "Trunk of the Sadler", room: 20, things: [T(50, "WheelOffroad", "Offroad Wheel", 5), T(51, "Crowbar", "Crowbar", 2), T(52, "PumpShotgun", "Shotgun", 3, "4 shells"), T(53, "Burger", "Burger", 1)] },
  ];
  const box = (id: string) => boxes.find((b) => b.id === id)!;
  const used = (b: Box) => b.things.reduce((n, t) => n + t.size, 0);
  const find = (key: string) => {
    const at = key.lastIndexOf(":");
    const b = box(key.slice(0, at));
    return { from: b, thing: b?.things.find((t) => t.id === Number(key.slice(at + 1))) };
  };

  function actions(b: Box, t: Thing): ItemView["actions"] {
    const a: ItemView["actions"] = [];
    if (b.kind === "hand") a.push({ id: "stow", label: "Put away" }, { id: "drop", label: "Drop" });
    else a.push({ id: "take", label: b.kind === "gear" ? "Take off" : "Take in hand" });
    if (WEARS[t.uname] && b.kind !== "gear") a.push({ id: "wear", label: "Wear" });
    if (t.uname === "Pizza" || t.uname === "Burger") a.push({ id: "use", label: "Eat" });
    return a;
  }

  function view(): InventoryView {
    return {
      boxes: boxes.map((b) => ({
        id: b.id, kind: b.kind, surface: b.surface, title: b.title, room: b.room, takeOnly: b.takeOnly, empty: b.empty,
        items: b.things.map((t) => ({ key: `${b.id}:${t.id}`, uname: t.uname, name: t.name, detail: t.detail, size: t.size, tip: t.tip, actions: actions(b, t) })),
      })),
      health: {
        parts: [
          { id: "head", label: "Head", wounds: 0 }, { id: "torso", label: "Torso", wounds: 0 },
          { id: "armR", label: "Arm R", wounds: 0 }, { id: "armL", label: "Arm L", wounds: 1 },
          { id: "groin", label: "Groin", wounds: 0 }, { id: "legR", label: "Leg R", wounds: 2 }, { id: "legL", label: "Leg L", wounds: 0 },
        ],
        bleed: { on: true, label: "Bleed", text: "0.12" },
        meters: [
          { id: "food", label: "Hunger", text: "38%", value: 38, tone: "warn" },
          { id: "water", label: "Thirst", text: "82%", value: 82, tone: "ok" },
          { id: "ko", label: "13.6% Unconscious", text: "", value: 13.6, tone: "warn" },
        ],
        tags: [{ label: "Painkill", tone: "warn" }, { label: "Wound Infect", tone: "bad" }],
      },
      texts: { ...UI_TEXTS_EN },
    };
  }

  function refuse(key: string, text: string) {
    deliver([{ t: "event", screen: "inventory", name: "refuse", data: { key, text } }]);
  }

  function move(key: string, to: string) {
    const { from, thing } = find(key);
    const dest = box(to);
    if (!thing || !dest || dest === from) return;
    if (dest.kind === "gear" && WEARS[thing.uname] !== dest.id) return refuse(key, `That does not go on your ${dest.title.toLowerCase()}`);
    if ((dest.kind === "pockets" || dest.kind === "bag") && BULKY.has(thing.uname)) return refuse(key, "Too big to stow");
    if (dest.room !== null && thing.size > dest.room - used(dest)) return refuse(key, `${dest.title} is full`);
    from.things = from.things.filter((t) => t !== thing);
    if ((dest.kind === "hand" || dest.kind === "gear") && dest.things.length) {
      from.things.push(dest.things[0]);
      dest.things = [];
    }
    dest.things.push(thing);
    deliver([{ t: "update", screen: "inventory", data: view() }]);
  }

  function act(key: string, id: string) {
    const { from, thing } = find(key);
    if (!thing) return;
    if (id === "take") return move(key, "hand");
    if (id === "drop") return move(key, "ground");
    if (id === "wear") return move(key, WEARS[thing.uname]);
    if (id === "stow") return move(key, thing.size <= 6 - used(box("pockets")) ? "pockets" : "bag");
    if (id === "use") {
      from.things = from.things.filter((t) => t !== thing);
      deliver([{ t: "update", screen: "inventory", data: view() }]);
    }
  }

  // What Lua draws (lib/modules/webview.lua), played here on the page's own element: the world behind, dimmed, and the
  // page layer faded in on open, faded out (lifted a little) on close, and "close" sent only once it is gone. Keys in
  // the preview: I toggles the inventory as the game's inventory key does, K closes it at once as a knock-out does,
  // Escape is the page's own. window.mockGame drives the same from a test script.
  const SHOW_MS = 90, HIDE_MS = 110, DIM = 0.35; // lib/modules/webview.lua FADE_IN_MS, FADE_OUT_MS, DIM_ALPHA
  const world = document.createElement("div");
  world.style.cssText = "position:fixed;inset:-40px;background:#20241c url(proto/backdrop.webp) center/cover;filter:blur(14px) brightness(0.95) saturate(0.9)";
  const dim = document.createElement("div");
  dim.style.cssText = "position:fixed;inset:0;background:#000;opacity:0";
  const app = document.getElementById("app")!;
  document.body.prepend(world, dim);
  app.style.opacity = "0";
  let open = false;
  let shown = 0; // the layer's opacity now, 0..1
  let fade: Animation[] = [];
  let after = 0;

  function fadeTo(to: number, ms: number, lift: boolean, then?: () => void) {
    const from = Number(getComputedStyle(app).opacity);
    fade.forEach((a) => a.cancel());
    clearTimeout(after);
    const span = Math.max(1, ms * Math.abs(to - from));
    const grow = (v: number) => `scale(${lift ? 1 + 0.015 * (1 - v) : 1})`;
    const opts: KeyframeAnimationOptions = { duration: span, easing: to > from ? "ease-out" : "ease-in" };
    fade = [
      app.animate([{ opacity: from, transform: grow(from) }, { opacity: to, transform: grow(to) }], opts),
      dim.animate([{ opacity: from * DIM }, { opacity: to * DIM }], opts),
    ];
    // nothing is left running: the end state is written and the animations dropped
    after = window.setTimeout(() => {
      fade.forEach((a) => a.cancel());
      fade = [];
      app.style.opacity = String(to);
      app.style.transform = "";
      dim.style.opacity = String(to * DIM);
      shown = to;
      then?.();
    }, span);
    app.style.opacity = String(from);
  }

  function show() {
    deliver([{ t: open ? "update" : "open", screen: "inventory", data: view() }]);
    open = true;
    fadeTo(1, SHOW_MS, false);
  }
  function hide(instant = false) {
    if (!open && !instant) return;
    open = false;
    if (instant) {
      fade.forEach((a) => a.cancel());
      clearTimeout(after);
      app.style.opacity = dim.style.opacity = "0";
      shown = 0;
      deliver([{ t: "close", screen: "inventory" }]);
      return;
    }
    fadeTo(0, HIDE_MS, true, () => !open && deliver([{ t: "close", screen: "inventory" }]));
  }
  window.addEventListener("keydown", (e) => {
    if (e.key === "i" || e.key === "I") open ? hide() : show();
    else if (e.key === "k" || e.key === "K") hide(true);
  });
  (window as unknown as { mockGame: object }).mockGame = { open: show, close: () => hide(), knockOut: () => hide(true), isOpen: () => open, shown: () => shown };

  return (msg: FromPage) => {
    if (msg.t === "ready") show();
    else if (msg.t === "closed") {
      open = true; // as Lua: the page said it closed; the layer fades and then "close" goes
      hide();
    } else if (msg.t === "action" && msg.screen === "inventory" && msg.action !== "painted") {
      // as Lua: the request is said to wait, the answer comes (an action slower, so its "Open..." shows), then none waits
      const busy = (key: string) => deliver([{ t: "event", screen: "inventory", name: "busy", data: { key } }]);
      busy(msg.args.key);
      setTimeout(() => {
        if (msg.action === "move") move(msg.args.key, msg.args.to);
        else act(msg.args.key, msg.args.id);
        busy("");
      }, msg.action === "move" ? 220 : 700);
    }
  };
}
