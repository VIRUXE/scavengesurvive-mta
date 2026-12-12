// Three.js side of the prototype: loads the item GLBs written by tools/ui_proto_assets.py and draws them in the
// three looks. Nothing here runs a render loop: a frame is drawn only when something changed, because in MTA every
// painted frame of the browser is a full texture upload.
import * as THREE from "three";
import { GLTFLoader } from "three/examples/jsm/loaders/GLTFLoader.js";
import { OutlineEffect } from "three/examples/jsm/effects/OutlineEffect.js";

export type Look = "ink" | "flat" | "sign";
export type Item = { uname: string; name: string; size: number; dims: number[]; thin: "x" | "y" | "z"; long: "x" | "y" | "z" };

// Blender axes of the manifest in glTF space (Y up)
export const AXIS = { x: new THREE.Vector3(1, 0, 0), y: new THREE.Vector3(0, 0, -1), z: new THREE.Vector3(0, 1, 0) };
const SIGN_GREEN = 0x15603e;

const loader = new GLTFLoader();
const models = new Map<string, Promise<THREE.Group>>();

export function loadItem(uname: string): Promise<THREE.Group> {
  let p = models.get(uname);
  if (!p) {
    p = loader.loadAsync(`proto/glb/${uname}.glb`).then((g) => g.scene);
    models.set(uname, p);
  }
  return p;
}

const bands = new THREE.DataTexture(new Uint8Array([96, 96, 96, 255, 205, 205, 205, 255, 255, 255, 255, 255]), 3, 1);
bands.minFilter = bands.magFilter = THREE.NearestFilter;
bands.needsUpdate = true;

export function dressed(source: THREE.Group, look: Look): THREE.Group {
  const root = source.clone(true);
  root.traverse((o) => {
    const mesh = o as THREE.Mesh;
    if (!mesh.isMesh) return;
    const from = (Array.isArray(mesh.material) ? mesh.material[0] : mesh.material) as THREE.MeshStandardMaterial;
    const common = { map: from.map, alphaTest: from.map && from.transparent ? 0.5 : 0, side: from.side };
    if (look === "ink") {
      mesh.material = new THREE.MeshToonMaterial({ ...common, color: from.color, gradientMap: bands });
    } else if (look === "flat") {
      mesh.material = new THREE.MeshStandardMaterial({ ...common, color: from.color, roughness: 0.75, metalness: 0 });
      mesh.castShadow = true;
    } else {
      mesh.material = new THREE.MeshBasicMaterial({ color: 0xffffff, side: from.side });
      mesh.material.userData.outlineParameters = { visible: false };
      const edges = new THREE.LineSegments(new THREE.EdgesGeometry(mesh.geometry, 38), new THREE.LineBasicMaterial({ color: SIGN_GREEN }));
      mesh.add(edges);
    }
  });
  return root;
}

export class Stage {
  readonly renderer: THREE.WebGLRenderer;
  private outline: OutlineEffect;
  private scene = new THREE.Scene();
  private camera = new THREE.OrthographicCamera(-1.15, 1.15, 1.15, -1.15, 0.1, 20);
  private spin = new THREE.Group(); // what the pointer turns
  private pose = new THREE.Group(); // lays the item with its thinnest side to the camera
  private table: THREE.Mesh;
  private key = new THREE.DirectionalLight(0xffffff, 2.6);
  private sky = new THREE.HemisphereLight(0xfff1dd, 0x5a468c, 1.5);
  private look: Look = "ink";
  private queued = 0;
  private ticket = 0;
  frames = 0;
  onFrame: (frames: number) => void = () => {};

  constructor(canvas: HTMLCanvasElement) {
    this.renderer = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: true, preserveDrawingBuffer: true });
    this.renderer.setClearColor(0x000000, 0);
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    this.outline = new OutlineEffect(this.renderer, { defaultThickness: 0.013, defaultColor: [0.03, 0.02, 0.05] });
    this.camera.position.set(0, 0, 6);
    this.key.position.set(-2.2, 3.2, 5);
    this.key.castShadow = true;
    this.key.shadow.mapSize.set(1024, 1024);
    Object.assign(this.key.shadow.camera, { left: -1.6, right: 1.6, top: 1.6, bottom: -1.6, near: 0.5, far: 14 });
    this.key.shadow.radius = 7;
    this.table = new THREE.Mesh(new THREE.PlaneGeometry(6, 6), new THREE.ShadowMaterial({ opacity: 0.42 }));
    this.table.receiveShadow = true;
    this.spin.add(this.pose);
    this.scene.add(this.spin, this.table, this.key, this.sky);
  }

  resize(css: number, ratio = Math.min(window.devicePixelRatio, 2)) {
    this.renderer.setPixelRatio(ratio);
    this.renderer.setSize(css, css, false);
    this.draw();
  }

  async show(item: Item, look: Look, keepTurn = false) {
    const ticket = ++this.ticket;
    const source = await loadItem(item.uname);
    if (ticket !== this.ticket) return;
    this.look = look;
    this.pose.clear();
    const model = dressed(source, look);
    const size = new THREE.Box3().setFromObject(model).getSize(new THREE.Vector3());
    model.scale.setScalar(1.7 / Math.max(size.x, size.y, size.z));
    this.pose.add(model);
    const z = AXIS[item.thin].clone();
    const x = AXIS[item.long].clone();
    const y = new THREE.Vector3().crossVectors(z, x);
    this.pose.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(x, y, z)).invert();
    const depth = (Math.min(...item.dims) / Math.max(...item.dims)) * 1.7;
    this.table.position.z = -depth / 2 - 0.01;
    this.table.visible = look === "flat";
    this.sky.intensity = look === "ink" ? 1.5 : 1.1;
    this.sky.groundColor.set(look === "ink" ? 0x5a468c : 0x8a8a84);
    if (!keepTurn) this.spin.rotation.set(look === "ink" ? -0.5 : 0, look === "ink" ? 0.62 : 0, 0);
    this.draw();
  }

  turn(dx: number, dy: number) {
    this.spin.rotation.y += dx;
    this.spin.rotation.x = Math.max(-1.5, Math.min(1.5, this.spin.rotation.x + dy));
    this.draw();
  }

  tilt(x: number, y: number) {
    this.spin.rotation.set(x, y, 0);
    this.draw();
  }

  /** Asks for one frame; many requests before the next animation frame cost one draw. */
  draw() {
    if (this.queued) return;
    this.queued = requestAnimationFrame(() => {
      this.queued = 0;
      this.drawNow();
    });
  }

  drawNow() {
    this.renderer.clear();
    if (this.look === "ink") this.outline.render(this.scene, this.camera);
    else this.renderer.render(this.scene, this.camera);
    this.frames += 1;
    this.onFrame(this.frames);
  }

  /** A still of an item, for use as an icon. */
  async still(item: Item, look: Look): Promise<string> {
    await this.show(item, look);
    cancelAnimationFrame(this.queued);
    this.queued = 0;
    this.drawNow();
    return this.renderer.domElement.toDataURL("image/png");
  }

  dispose() {
    cancelAnimationFrame(this.queued);
    this.renderer.dispose();
  }
}
