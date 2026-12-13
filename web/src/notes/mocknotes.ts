// What the notes preview's stand-in game sends (ui/client/webnotes.lua sends the same events), in English, Portuguese
// and Russian, so long words can be checked against the band. Nothing here ships.
export type Lang = "en" | "pt" | "ru";

const T: Record<Lang, Record<string, string>> = {
  en: {
    equipped: "Equipped",
    refused: "Not here: the armour has to touch the bodywork. Press [LALT] to show the mouse",
    lugnuts: "Front left wheel\n3 of 5 lug nuts off",
    padlock: "Padlock key\nKeep it in your pockets to open the lock\nDrop it and anyone can open it",
    tip: "Hold [F] on a bag or a box to pick it up with everything inside. A tap opens it.",
    footer: "Type /tooltips to turn these off",
    progress: "Repairing the engine (let go of [F] to stop)",
  },
  pt: {
    equipped: "Equipado",
    refused: "Aqui não: a blindagem tem de tocar na carroçaria",
    lugnuts: "Roda dianteira esquerda\n3 de 5 porcas retiradas",
    padlock: "Chave do cadeado\nGuarda-a nos bolsos para abrires o cadeado\nSe a largares, qualquer pessoa o pode abrir",
    tip: "Mantém [F] premido sobre um saco ou uma caixa para o apanhares com tudo o que tem dentro. Um toque abre-o.",
    footer: "Escreve /tooltips para desligar estas dicas",
    progress: "A reparar o motor",
  },
  ru: {
    equipped: "Экипировано",
    refused: "Не здесь: броня должна касаться кузова",
    lugnuts: "Переднее левое колесо\nСнято 3 из 5 гаек",
    padlock: "Ключ от навесного замка\nДержите его в карманах, чтобы открыть замок\nВыбросите его, и открыть сможет любой",
    tip: "Удерживайте [F] на сумке или ящике, чтобы подобрать его со всем содержимым. Короткое нажатие открывает его.",
    footer: "Введите /tooltips, чтобы отключить подсказки",
    progress: "Ремонт двигателя",
  },
};

export const text = (lang: Lang, key: string) => T[lang][key] ?? key;
