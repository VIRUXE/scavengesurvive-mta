// The tutorial is passive. The server decides the stage, Lua selects the exact action and localises it.
export type TutorialView = {
  unit: number;
  stage: number; // 0 preparing, 1..6 underway, 7 complete
  hint: string;
  title: string;
  steps: string[];
  key?: string;
  verb: string;
  action: string;
  detail: string;
  tool?: string;
  toolName?: string;
  progress?: number; // engine repair percentage or number of flat tyres replaced
  good?: string;
  tipsLabel: string;
  tip?: string;
  tipIndex?: number;
  tipCount?: number;
  tipKey?: string; // the key that steps through the tips
  tipNext?: string; // its label ("Next")
};
