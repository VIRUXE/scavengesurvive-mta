// A HUD or field guide item lying on a scrap of tarp, seen from above under the one lamp. One frame is drawn
// when the item (or the size of the strip) changes and nothing after it: there is no animation loop, because in MTA
// every painted frame of the browser is a full texture upload.
import * as THREE from "three";
import { send } from "../bridge/host";
import { AXIS, loadModel, setModelBase } from "../models";

declare const __GAME__: boolean; // true in the build that ships in the resource
// in the game the models are the items resource's own files (shipped once, read by both pages); in the preview they
// are where the inventory preview reads them
setModelBase(__GAME__ ? "http://mta/items/web/models/" : "models/");

export class HeldRender {
  private renderer: THREE.WebGLRenderer;
  private scene = new THREE.Scene();
  private camera = new THREE.OrthographicCamera(0, 1, 0, -1, 1, 4000);
  private lamp = new THREE.DirectionalLight(0xfff4e2, 2.4);
  private cloth: THREE.Mesh;
  private thing: THREE.Object3D | null = null;
  private asked = "";
  private w = 1;
  private h = 1;
  /** Frames drawn so far (the preview reads it to check that nothing is drawn while idle). */
  frames = 0;

  constructor(canvas: HTMLCanvasElement) {
    this.renderer = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: true });
    // Chromium takes the context away when its GPU process restarts (three keeps it restorable): the one frame drawn
    // is gone with it, so it is drawn again once the context is back
    canvas.addEventListener("webglcontextlost", this.lost);
    canvas.addEventListener("webglcontextrestored", this.restored);
    this.renderer.setClearColor(0x000000, 0);
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    this.camera.position.z = 2000;
    this.lamp.castShadow = true;
    this.lamp.shadow.radius = 4;
    this.lamp.shadow.bias = -0.0008;
    this.lamp.shadow.mapSize.set(1024, 1024);
    this.cloth = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShadowMaterial({ opacity: 0.5 }));
    this.cloth.receiveShadow = true;
    this.scene.add(this.lamp, this.lamp.target, this.cloth, new THREE.HemisphereLight(0xffffff, 0x77786c, 1.25));
  }

  /** The canvas's size in CSS pixels changed: draws the frame again at the new size. */
  resize(w: number, h: number) {
    if (w < 1 || h < 1 || (w === this.w && h === this.h)) return;
    this.w = w;
    this.h = h;
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
    this.renderer.setSize(w, h, false);
    Object.assign(this.camera, { left: 0, right: w, top: 0, bottom: -h });
    this.camera.updateProjectionMatrix();
    this.cloth.scale.set(w * 2, h * 2, 1);
    this.cloth.position.set(w / 2, -h / 2, 0);
    const reach = Math.max(w, h);
    this.lamp.target.position.set(w / 2, -h / 2, 0);
    this.lamp.position.set(w / 2 - reach * 0.55, -h / 2 + reach * 0.75, reach * 1.6);
    Object.assign(this.lamp.shadow.camera, { left: -reach, right: reach, top: reach, bottom: -reach, near: 1, far: reach * 4 });
    this.lamp.shadow.camera.updateProjectionMatrix();
    this.fit();
    this.draw();
  }

  /** Shows an item type's model; true once it is drawn, false when it has none or it would not load (the HUD then shows
   * the name alone). A newer call wins over one still loading. */
  async show(uname: string): Promise<boolean> {
    this.asked = uname;
    const model = await loadModel(uname);
    if (this.asked !== uname) return false;
    if (this.thing) this.scene.remove(this.thing);
    this.thing = null;
    if (!model) return false;
    const { object, shape } = model;
    const sorted = [...shape.dims].sort((a, b) => a - b);
    const long = Math.max(sorted[2], 1e-4);
    object.scale.setScalar(1 / long); // one unit long: the holder's scale is then its length in pixels
    // the thinnest side faces the lamp, the longest lies across the scrap, as on the inventory's cloths
    const pose = new THREE.Group();
    const z = AXIS[shape.thin].clone(), x = AXIS[shape.long].clone();
    pose.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(x, new THREE.Vector3().crossVectors(z, x), z)).invert();
    pose.add(object);
    const holder = new THREE.Group();
    holder.rotation.z = 0.1; // lying a little crooked, as a thing put down by hand
    holder.add(pose);
    holder.userData = { across: sorted[1] / long, thick: sorted[0] / long };
    this.thing = holder;
    this.scene.add(holder);
    this.fit();
    this.draw();
    return true;
  }

  private fit() {
    const t = this.thing;
    if (!t) return;
    const { across, thick } = t.userData as { across: number; thick: number };
    const scale = Math.min(this.w * 0.78, (this.h * 0.74) / Math.max(across, 0.05));
    t.scale.setScalar(scale);
    t.position.set(this.w / 2, -this.h / 2, 0);
    t.children[0].position.z = thick / 2;
  }

  private draw() {
    if (!this.thing) return;
    this.renderer.render(this.scene, this.camera);
    this.frames++;
  }

  private lost = () => {
    send({ t: "error", text: "webgl context lost (held)" }); // to the game log: how often clients lose it
  };

  private restored = () => {
    this.draw();
  };

  dispose() {
    this.renderer.domElement.removeEventListener("webglcontextlost", this.lost);
    this.renderer.domElement.removeEventListener("webglcontextrestored", this.restored);
    this.renderer.dispose();
  }
}
