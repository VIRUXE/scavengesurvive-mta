// What the HUD preview's stand-in game sends (hud/client/main.lua builds the same views): a few moments of play, each in
// English, Portuguese and Russian, so long words can be checked against the strip. Nothing here ships.
import type { HudView } from "./types";

export type Lang = "en" | "pt" | "ru";
export const SCENES = ["foot", "fight", "dive", "toxic", "drive", "crowded", "staff", "nomodel", "dupes"] as const;
export type Scene = (typeof SCENES)[number];

// every text the views use, by language
const T: Record<Lang, Record<string, string>> = {
  en: {
    Health: "Health", Armour: "Armour", Food: "Food", Water: "Water", Breath: "Breath", Protection: "Protection", Poison: "Poison",
    M9: "M9", AK: "AK-47", Spray: "Spray Paint", Wrench: "Tyre Wrench", Nothing: "Mystery Box",
    pick: "Pick up", trunk: "Open the trunk", hold: "(Hold) Remove Left Door", engine: "Start the engine", lights: "Lights", lock: "Lock the doors",
    drop: "Give to Kaija", reload: "Reload", bandage: "(Hold) Bandage yourself", radio: "Radio", seat: "Change seat",
    gas: "Breathing gas", bleeding: "Bleeding", talk: "Talking [Local] - 3 hear you", nobody: "Nobody hears you [Local]", you: "Mako (You)",
    sadler: "Sadler", area: "Palomino Creek", skill: "Engine repair",
    s1: "Engine repair", s2: "First aid", s3: "Lock picking", s4: "Cooking", s5: "Crafting", s6: "Driving", s7: "Fishing", s8: "Wood cutting", s9: "Tyre fitting", s10: "Electronics",
  },
  pt: {
    Health: "Saúde", Armour: "Colete", Food: "Comida", Water: "Água", Breath: "Fôlego", Protection: "Proteção", Poison: "Envenenamento",
    M9: "M9", AK: "AK-47", Spray: "Tinta em spray", Wrench: "Chave de rodas", Nothing: "Caixa misteriosa",
    pick: "Apanhar", trunk: "Abrir a bagageira", hold: "(Manter) Retirar a porta esquerda", engine: "Ligar o motor", lights: "Faróis", lock: "Trancar as portas",
    drop: "Dar à Kaija", reload: "Recarregar", bandage: "(Manter) Ligar as próprias feridas", radio: "Rádio", seat: "Mudar de lugar",
    gas: "A respirar gás", bleeding: "A sangrar", talk: "A falar [Local] - 3 ouvem-te", nobody: "Ninguém te ouve [Local]", you: "Mako (Tu)",
    sadler: "Sadler", area: "Riacho de Palomino", skill: "Reparação de motores",
    s1: "Reparação de motores", s2: "Primeiros socorros", s3: "Abertura de fechaduras", s4: "Culinária", s5: "Fabrico", s6: "Condução", s7: "Pesca", s8: "Corte de madeira", s9: "Montagem de pneus", s10: "Eletrónica",
  },
  ru: {
    Health: "Здоровье", Armour: "Бронежилет", Food: "Еда", Water: "Вода", Breath: "Дыхание", Protection: "Защита", Poison: "Отравление",
    M9: "M9", AK: "АК-47", Spray: "Аэрозольная краска", Wrench: "Баллонный ключ", Nothing: "Загадочная коробка",
    pick: "Подобрать", trunk: "Открыть багажник", hold: "(Удерживать) Снять левую дверь", engine: "Завести двигатель", lights: "Фары", lock: "Запереть двери",
    drop: "Отдать Kaija", reload: "Перезарядить", bandage: "(Удерживать) Перевязать себя", radio: "Рация", seat: "Пересесть",
    gas: "Вдыхает газ", bleeding: "Кровотечение", talk: "Говорит [Рядом] - слышат 3", nobody: "Вас никто не слышит [Рядом]", you: "Mako (Вы)",
    sadler: "Sadler", area: "Ручей Паломино", skill: "Ремонт двигателей",
    s1: "Ремонт двигателей", s2: "Первая помощь", s3: "Взлом замков", s4: "Кулинария", s5: "Изготовление", s6: "Вождение", s7: "Рыбалка", s8: "Рубка дров", s9: "Шиномонтаж", s10: "Электроника",
  },
};

export function text(lang: Lang, key: string) {
  return T[lang][key] ?? key;
}

const SKILL_VALUES = [0.92, 0.81, 0.66, 0.58, 0.44, 0.37, 0.25, 0.18, 0.09, 0.04];

export function view(scene: Scene, lang: Lang, unit: number): HudView {
  const t = (k: string) => text(lang, k);
  const meter = (id: HudView["meters"][number]["id"], value: number, tone: "ok" | "warn" | "bad") => ({ id, label: t(id[0].toUpperCase() + id.slice(1)), value, tone });
  const key = (k: string, x: string) => ({ key: k, text: t(x) });
  const skills = (n: number) => SKILL_VALUES.slice(0, n).map((value, i) => ({ name: t(`s${i + 1}`), value }));
  const v: HudView = {
    unit,
    held: null,
    meters: [],
    stamps: [],
    clock: "14:32",
    combat: false,
    keys: [],
    voice: { talking: [], transmitting: null },
    skills: skills(6),
    vehicle: null,
    url: "scavengesurvive-reborn.com",
    texts: {},
  };
  switch (scene) {
    case "foot":
      v.held = { uname: "M9Pistol", name: t("M9"), ammo: { clip: 12, reserve: 48 } };
      v.meters = [meter("health", 72, "ok"), meter("food", 27, "warn"), meter("water", 64, "ok")];
      v.keys = [key("F", "pick"), key("G", "drop")];
      break;
    case "fight":
      v.combat = true;
      v.clock = "02:07";
      v.held = { uname: "AK47Rifle", name: t("AK"), ammo: { clip: 3, reserve: 0 } };
      v.meters = [meter("health", 34, "bad"), meter("armour", 58, "ok"), meter("food", 61, "ok"), meter("water", 18, "bad")];
      v.stamps = [{ label: t("bleeding"), tone: "bad" }];
      v.keys = [key("R", "reload")];
      v.voice = { talking: [t("you"), "Kaija"], transmitting: { label: t("talk") } };
      break;
    case "dive":
      v.meters = [meter("health", 90, "ok"), meter("breath", 22, "bad"), meter("food", 55, "ok"), meter("water", 47, "ok")];
      break;
    case "toxic":
      v.held = { uname: "SprayPaint", name: t("Spray") };
      v.meters = [meter("health", 57, "warn"), meter("food", 40, "ok"), meter("water", 35, "ok"), meter("protection", 40, "bad"), meter("poison", 46, "bad")];
      v.stamps = [{ label: t("gas"), tone: "bad" }];
      break;
    case "drive":
      v.vehicle = { name: t("sadler") };
      v.meters = [meter("health", 100, "ok"), meter("food", 81, "ok"), meter("water", 76, "ok")];
      v.keys = [key("Y", "engine"), key("L", "lights"), key("NUM+", "lock")];
      v.voice = { talking: ["Dmitri_K"], transmitting: null };
      break;
    case "crowded":
      v.combat = true;
      v.held = { uname: "Wrench", name: t("Wrench") };
      v.meters = [meter("health", 38, "bad"), meter("armour", 100, "ok"), meter("food", 19, "bad"), meter("water", 29, "warn"), meter("breath", 64, "ok"), meter("protection", 80, "ok"), meter("poison", 12, "warn")];
      v.stamps = [{ label: t("gas"), tone: "bad" }, { label: t("bleeding"), tone: "warn" }];
      v.keys = [key("F", "pick"), key("G", "drop"), key("H", "hold"), key("E", "trunk"), key("Y", "engine"), key("LCTRL", "bandage"), key("B", "radio"), key("NUM+", "seat"), key("MOUSE1", "pick"), key("SPACE", "lights"), key("LALT", "lock")];
      v.voice = { talking: [t("you"), "Kaija", "Dmitri_K", "Tiago"], transmitting: { label: t("nobody"), tone: "bad" } };
      v.skills = skills(10);
      v.vehicle = { name: t("sadler") };
      break;
    case "staff":
      v.clock = "";
      v.skills = [];
      break;
    case "dupes": // Lua does not promise different entries: equal key lines, two players of one name, a stamp twice
      v.meters = [meter("health", 66, "ok"), meter("health", 66, "ok"), meter("food", 50, "ok")];
      v.stamps = [{ label: t("bleeding"), tone: "bad" }, { label: t("bleeding"), tone: "bad" }];
      v.keys = [key("F", "pick"), key("F", "pick"), key("G", "drop")];
      v.voice = { talking: ["Kaija", "Kaija", t("you")], transmitting: null };
      v.skills = [{ name: t("s1"), value: 0.5 }, { name: t("s1"), value: 0.5 }];
      break;
    case "nomodel":
      v.held = { uname: "NoSuchThing", name: t("Nothing") };
      v.meters = [meter("health", 66, "ok")];
      break;
  }
  return v;
}

/** The view as Lua's JSON writer may send it: empty lists as {}, nil fields left out, numbers as strings. */
export function luaish(v: HudView): unknown {
  const empty = (a: unknown[]) => (a.length ? a : {});
  const out: Record<string, unknown> = { ...v, unit: String(v.unit), meters: empty(v.meters), stamps: empty(v.stamps), keys: empty(v.keys), skills: empty(v.skills), texts: [] };
  if (!v.held) delete out.held;
  if (!v.vehicle) delete out.vehicle;
  if (!v.clock) delete out.clock;
  if (!v.combat) delete out.combat;
  out.voice = v.voice.transmitting ? { ...v.voice, talking: empty(v.voice.talking) } : { talking: empty(v.voice.talking) };
  return out;
}
