// Every design by its name (logic.design in Lua picks the name). A design not ported yet is missing here and the page
// shows the standard cluster in its place, so a vehicle always has a dashboard.
import type { DesignFactory } from "../kit";
import type { DesignName } from "../types";
import boat from "./boat";
import classic from "./classic";
import helicopter from "./helicopter";
import hovercraft from "./hovercraft";
import jet from "./jet";
import motorbike from "./motorbike";
import offroad from "./offroad";
import plane from "./plane";
import plant from "./plant";
import quad from "./quad";
import scooter from "./scooter";
import sports from "./sports";
import standard from "./standard";
import tank from "./tank";
import truck from "./truck";

export const DESIGNS: Partial<Record<DesignName, DesignFactory>> = {
  standard,
  sports,
  classic,
  motorbike,
  scooter,
  quad,
  boat,
  hovercraft,
  truck,
  offroad,
  plant,
  tank,
  helicopter,
  plane,
  jet,
};

/** The design shown for `name`: its own, or the standard one until it is ported. */
export function designFor(name: DesignName): { name: DesignName; factory: DesignFactory } {
  const own = DESIGNS[name];
  return own ? { name, factory: own } : { name: "standard", factory: standard };
}
