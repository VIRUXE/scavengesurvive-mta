export type Topic = {
  id: string;
  title: string;
  steps?: string[];
  rows?: [string, string][];
  columns?: [string, string];
  tip?: string;
  warn?: string;
};

export type HelpView = {
  code: string;
  topics: Topic[];
  labels: Record<"title" | "hint" | "guide" | "wiki" | "search" | "none" | "defaults" | "close" | "back" | "next" | "tipLabel" | "warnLabel", string>;
};

export type Layer = { id: string; title: string; caption: string };
export type Article = {
  title: string;
  html: string;
  model?: string;
  sections: { id: string; title: string }[];
  layers?: Layer[];
};
export type Book = Record<string, Article>;
export type Language = "en" | "pt";
