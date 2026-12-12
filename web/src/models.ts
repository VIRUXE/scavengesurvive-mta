// Which 3D model an item type uses and how it lies: models/index.json is written by tools/ui_models.py.
import * as THREE from "three";
import { GLTFLoader } from "three/examples/jsm/loaders/GLTFLoader.js";

export type Shape = { dims: number[]; thin: "x" | "y" | "z"; long: "x" | "y" | "z" };
type Index = { items: Record<string, string>; models: Record<string, Shape> };

// Blender axes (as the index gives them) in glTF space, which is Y up
export const AXIS = { x: new THREE.Vector3(1, 0, 0), y: new THREE.Vector3(0, 0, -1), z: new THREE.Vector3(0, 1, 0) };
const BOX: Shape = { dims: [0.3, 0.22, 0.16], thin: "z", long: "x" };

let index: Promise<Index> | null = null;
let base = "models/"; // the items page reads them beside itself; another page reads them from the items resource
const loader = new GLTFLoader();
const loaded = new Map<string, Promise<THREE.Object3D | null>>();

/** Where models/index.json and m<id>.glb are: "models/" (beside the page, the default), or another resource's folder
 * ("http://mta/items/web/models/": the HUD, so the models are not shipped twice). Call before the first model. */
export function setModelBase(url: string) {
  if (url === base) return;
  base = url.endsWith("/") ? url : url + "/";
  index = null;
  loaded.clear();
}

function getIndex() {
  // a failed fetch is forgotten, so the next model asked for tries again (the items resource's files may not have
  // arrived yet when another page starts); nothing retries on its own
  if (index) return index;
  const p: Promise<Index> = fetch(base + "index.json")
    .then((r) => r.json() as Promise<Index>)
    .catch(() => {
      if (index === p) index = null;
      return { items: {}, models: {} };
    });
  index = p;
  return p;
}

/** The model of an item type and its shape; null when the type has none or it will not load. */
export async function loadModel(uname: string): Promise<{ object: THREE.Object3D; shape: Shape } | null> {
  const idx = await getIndex();
  const id = idx.items[uname];
  if (!id || !idx.models[id]) return null;
  let p = loaded.get(id);
  if (!p) {
    const glb: Promise<THREE.Object3D | null> = loader.loadAsync(`${base}m${id}.glb`).then(
      (g) => g.scene as THREE.Object3D,
      () => {
        if (loaded.get(id) === glb) loaded.delete(id); // tried again the next time it is asked for
        return null;
      },
    );
    p = glb;
    loaded.set(id, p);
  }
  const scene = await p;
  return scene ? { object: lit(scene.clone(true)), shape: idx.models[id] } : null;
}

/** The model of an item type and its shape; a plain box when the type has none or it will not load. */
export async function modelOf(uname: string): Promise<{ object: THREE.Object3D; shape: Shape }> {
  const model = await loadModel(uname);
  if (model) return model;
  const box = new THREE.Mesh(new THREE.BoxGeometry(BOX.dims[0], BOX.dims[2], BOX.dims[1]), new THREE.MeshStandardMaterial({ color: 0xb08a5a, roughness: 0.9 }));
  box.castShadow = true;
  return { object: box, shape: BOX };
}

function lit(root: THREE.Object3D) {
  root.traverse((o) => {
    const mesh = o as THREE.Mesh;
    if (!mesh.isMesh) return;
    const from = (Array.isArray(mesh.material) ? mesh.material[0] : mesh.material) as THREE.MeshStandardMaterial;
    mesh.material = new THREE.MeshStandardMaterial({ map: from.map, color: from.color, alphaTest: from.map && from.transparent ? 0.5 : 0, side: from.side, roughness: 0.75, metalness: 0 });
    mesh.castShadow = true;
  });
  return root;
}
