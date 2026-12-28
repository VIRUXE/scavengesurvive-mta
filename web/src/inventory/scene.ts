// One see-through WebGL canvas over the whole inventory: every item is the real model lying on its surface, lit by one
// lamp that casts its shadow on the cloth. The page says where each item belongs (in CSS pixels); the scene moves
// items there and draws only while something is still moving, because in MTA every painted frame of the browser is a
// full texture upload.
import * as THREE from "three";
import { send } from "../bridge/host";
import { AXIS, modelOf } from "../models";
import type { Pose } from "./arrival";

/** A short motion that moves things together with their surfaces (inventory/arrival.ts): stepped once per drawn frame,
 * before the frame is drawn; false from the frame it has ended. */
export type Motion = { step(now: number): boolean; pose(id: string): Pose | null };

/** A slot the page measured: `box` is the most room the item may fill around the centre x, y. */
export type Placed = { id: string; uname: string; x: number; y: number; width: number; height: number; pane: DOMRect | null };

type Body = {
  root: THREE.Group; // position on the cloth and size in pixels
  lean: THREE.Group; // lift and tilt while carried
  x: number; y: number; tx: number; ty: number;
  lift: number; tlift: number;
  rx: number; ry: number;
  scale: number; // pixels per model unit now
  fit: Placed;
  across: number; // the model's size across the slot, as a share of its length
  thick: number;
  held: boolean;
  clip?: THREE.Plane[];
};

const turnOf = (id: string) => (([...id].reduce((a, c) => a + c.charCodeAt(0), 0) % 13) - 6) * 0.03;
const LIFT = 64;

export class Scene {
  private renderer: THREE.WebGLRenderer;
  private scene = new THREE.Scene();
  private camera = new THREE.OrthographicCamera(0, 1, 0, -1, 1, 6000);
  private lamp = new THREE.DirectionalLight(0xfff4e2, 2.4);
  private cloth: THREE.Mesh;
  private bodies = new Map<string, Body>();
  private frame = 0;
  private last = 0;
  private unit = 1; // the interface scale: lifts and leans grow with it
  private motion: Motion | null = null;
  private motionDone: (() => void) | null = null;
  /** Frames drawn so far (the preview reads it to check that nothing is drawn while idle). */
  frames = 0;

  constructor(canvas: HTMLCanvasElement) {
    this.renderer = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: true });
    canvas.addEventListener("webglcontextlost", this.lost);
    canvas.addEventListener("webglcontextrestored", this.restored);
    this.renderer.setClearColor(0x000000, 0);
    this.renderer.localClippingEnabled = true;
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    this.camera.position.z = 3000;
    this.lamp.castShadow = true;
    this.lamp.shadow.radius = 5;
    this.lamp.shadow.bias = -0.0008;
    this.cloth = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShadowMaterial({ opacity: 0.5 }));
    this.cloth.receiveShadow = true;
    this.scene.add(this.lamp, this.lamp.target, this.cloth, new THREE.HemisphereLight(0xffffff, 0x77786c, 1.25));
  }

  resize(unit: number) {
    const w = window.innerWidth, h = window.innerHeight;
    this.unit = unit;
    const ratio = Math.min(window.devicePixelRatio, 2);
    if (this.camera.right === w && this.camera.bottom === -h && this.renderer.getPixelRatio() === ratio) return;
    this.renderer.setPixelRatio(ratio);
    this.renderer.setSize(w, h, false);
    Object.assign(this.camera, { left: 0, right: w, top: 0, bottom: -h });
    this.camera.updateProjectionMatrix();
    this.cloth.scale.set(w * 1.5, h * 1.5, 1);
    this.cloth.position.set(w / 2, -h / 2, 0);
    const reach = Math.max(w, h) * 0.75;
    const map = h >= 2160 ? 4096 : 2048; // reserve the large shadow buffer for 4K
    if (this.lamp.shadow.mapSize.x !== map) {
      this.lamp.shadow.mapSize.set(map, map);
      this.lamp.shadow.map?.dispose();
      this.lamp.shadow.map = null;
    }
    this.lamp.target.position.set(w / 2, -h / 2, 0);
    this.lamp.position.set(w / 2 - reach * 0.55, -h / 2 + reach * 0.75, reach * 1.6);
    Object.assign(this.lamp.shadow.camera, { left: -reach, right: reach, top: reach, bottom: -reach, near: 1, far: reach * 4 });
    this.lamp.shadow.camera.updateProjectionMatrix();
    this.wake();
  }

  /** Where every item should lie now. `snap` moves them at once (a scroll or resize, not a change of place). */
  place(list: Placed[], snap = false) {
    const seen = new Set<string>();
    for (const p of list) {
      seen.add(p.id);
      let b = this.bodies.get(p.id);
      if (!b) {
        const root = new THREE.Group(), lean = new THREE.Group();
        root.add(lean);
        this.scene.add(root);
        const made: Body = { root, lean, x: p.x, y: p.y, tx: p.x, ty: p.y, lift: 0, tlift: 0, rx: 0, ry: 0, scale: 0, fit: p, across: 1, thick: 0.2, held: false };
        b = made;
        this.bodies.set(p.id, made);
        modelOf(p.uname).then(({ object, shape }) => {
          if (this.bodies.get(p.id) !== made) return;
          const sorted = [...shape.dims].sort((a, c) => a - c);
          const long = Math.max(sorted[2], 1e-4);
          object.scale.setScalar(1 / long); // one unit long: the body's scale is then its length in pixels
          const pose = new THREE.Group();
          const z = AXIS[shape.thin].clone(), x = AXIS[shape.long].clone();
          pose.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(x, new THREE.Vector3().crossVectors(z, x), z)).invert();
          pose.add(object);
          const turn = new THREE.Group();
          turn.rotation.z = turnOf(p.id);
          turn.add(pose);
          made.lean.add(turn);
          this.clipToPane(made);
          made.across = sorted[1] / long;
          made.thick = sorted[0] / long;
          made.scale = this.fitted(made);
          this.wake();
        });
      }
      b.tx = p.x;
      b.ty = p.y;
      b.fit = p;
      this.clipToPane(b);
      if (snap && !b.held) Object.assign(b, { x: p.x, y: p.y, scale: this.fitted(b) });
    }
    for (const [id, b] of this.bodies) {
      if (!seen.has(id)) this.remove(id, b);
    }
    this.wake();
  }

  private fitted(b: Body) {
    return Math.min(b.fit.width, b.fit.height / Math.max(b.across, 0.05));
  }

  // The canvas sits outside the scrolling lists. Clip even a partly visible row to
  // the same edges as its label, except while carrying the model between boxes.
  private clipToPane(b: Body) {
    const { pane, y, height } = b.fit;
    if (!b.held && pane) {
      b.clip ??= [new THREE.Plane(new THREE.Vector3(0, -1, 0)), new THREE.Plane(new THREE.Vector3(0, 1, 0))];
      b.clip[0].constant = -pane.top;
      b.clip[1].constant = pane.bottom;
      b.root.visible = y + height > pane.top && y - height < pane.bottom;
    } else {
      b.root.visible = true;
      if (!b.clip) return;
      b.clip = undefined;
    }
    b.lean.traverse((o) => {
      if (o instanceof THREE.Mesh) {
        o.material.clippingPlanes = b.clip ?? null;
        o.material.clipShadows = !!b.clip;
      }
    });
  }

  has(id: string) {
    return this.bodies.has(id);
  }

  /** The item follows the pointer, lifted off the cloth and leaning into the movement. */
  carry(id: string, x: number, y: number, dx: number, dy: number) {
    const b = this.bodies.get(id);
    if (!b) return;
    if (!b.held) {
      b.held = true;
      this.clipToPane(b);
    }
    b.x = x;
    b.y = y;
    b.tlift = LIFT * this.unit;
    const lean = 0.012 / this.unit;
    b.ry = Math.max(-0.6, Math.min(0.6, b.ry + dx * lean));
    b.rx = Math.max(-0.6, Math.min(0.6, b.rx + dy * lean));
    this.wake();
  }

  /** Let go: `wait` keeps it hovering where it is until the game has answered. */
  drop(id: string, wait = false) {
    const b = this.bodies.get(id);
    if (!b) return;
    b.held = wait;
    b.tlift = wait ? (LIFT / 3) * this.unit : 0;
    this.clipToPane(b);
    this.wake();
  }

  /** Plays a motion: the scene draws every frame until it ends, then calls done once. A motion already playing is
   * dropped without its done. */
  play(motion: Motion, done: () => void) {
    this.motion = motion;
    this.motionDone = done;
    this.wake();
  }

  private wake() {
    if (!this.frame) {
      this.last = performance.now();
      this.frame = requestAnimationFrame(this.step);
    }
  }

  private step = (now: number) => {
    this.frame = 0;
    const k = 1 - Math.exp(-Math.min(now - this.last, 100) / 70);
    this.last = now;
    let moving = false;
    const motion = this.motion;
    const live = motion ? motion.step(now) : false; // moves the surfaces in this same frame, so things stay on them
    for (const [id, b] of this.bodies) {
      const want = this.fitted(b);
      if (!b.held) {
        b.x += (b.tx - b.x) * k;
        b.y += (b.ty - b.y) * k;
      }
      b.scale += (want - b.scale) * k;
      b.lift += (b.tlift - b.lift) * k;
      b.rx *= 1 - k * 0.6;
      b.ry *= 1 - k * 0.6;
      // where it is drawn: where it lies, carried along by its surface while that is being laid down
      let x = b.x, y = b.y, s = 1, turn = 0, lift = b.lift;
      const pose = motion && !b.held ? motion.pose(id) : null;
      if (pose) {
        const dx = (b.x - pose.cx) * pose.s, dy = (b.y - pose.cy) * pose.s;
        const cos = Math.cos(pose.r), sin = Math.sin(pose.r);
        x = pose.cx + dx * cos - dy * sin;
        y = pose.cy + dx * sin + dy * cos;
        s = pose.s;
        turn = pose.r;
        lift += pose.lift;
      }
      const grown = Math.max(b.scale, 1e-3) * (1 + lift / (420 * this.unit)) * s;
      b.root.position.set(x, -y, 0);
      b.root.rotation.z = -turn; // clockwise on screen is clockwise seen from the camera above
      b.root.scale.setScalar(grown);
      b.lean.position.z = b.thick / 2 + lift / grown;
      b.lean.rotation.set(b.rx, b.ry, 0);
      if (!b.held && Math.abs(b.tx - b.x) + Math.abs(b.ty - b.y) > 0.3) moving = true;
      if (Math.abs(b.tlift - b.lift) > 0.3 || Math.abs(b.rx) + Math.abs(b.ry) > 0.004 || Math.abs(want - b.scale) > 0.3) moving = true;
    }
    this.renderer.render(this.scene, this.camera);
    this.frames++;
    if (motion && !live && this.motion === motion) {
      // the frame just drawn is the one at rest
      const done = this.motionDone;
      this.motion = this.motionDone = null;
      done?.();
    }
    if (moving || live) this.frame = requestAnimationFrame(this.step);
  };

  private lost = () => {
    send({ t: "error", text: "webgl context lost (inventory)" }); // to the game log: how often clients lose it
  };

  private restored = () => {
    if (this.bodies.size) this.wake();
  };

  private remove(id: string, b: Body) {
    this.scene.remove(b.root);
    this.bodies.delete(id);
    // models.ts shares geometry and textures between instances, but gives each mesh its own material.
    b.root.traverse((o) => {
      if (o instanceof THREE.Mesh) o.material.dispose();
    });
  }

  reset() {
    cancelAnimationFrame(this.frame);
    this.frame = 0;
    this.motion = this.motionDone = null;
    for (const [id, b] of this.bodies) this.remove(id, b);
    this.renderer.clear();
  }

  dispose() {
    this.reset();
    this.renderer.domElement.removeEventListener("webglcontextlost", this.lost);
    this.renderer.domElement.removeEventListener("webglcontextrestored", this.restored);
    this.lamp.shadow.dispose();
    this.cloth.geometry.dispose();
    (this.cloth.material as THREE.Material).dispose();
    this.renderer.dispose();
  }
}
