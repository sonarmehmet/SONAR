import { useEffect, useRef } from 'react';
import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import tokens from '@shared/design-tokens.json';
import type { SonarData } from '../core/types';
import type { BuildingFloorLayout } from '../core/layout';

export type Quality = 'low' | 'high';
export interface Selection { kind: 'department' | 'room'; id: string }

interface Props {
  data: SonarData;
  layouts: BuildingFloorLayout[];
  selection: Selection | null;
  focusFloorId: string | null;
  quality: Quality;
  resetSignal: number;
  onSelect: (s: Selection | null) => void;
  onFocusFloor: (id: string | null) => void;
}

const C = tokens.color;
const S = tokens.scene;
/** Katlar arası görsel boşluk: alttaki katlar üsttekinin arkasında kalmasın. */
const GAP = 1.5;
const floorY = (order: number) => order * S.floorHeight * GAP;
const STATUS_COLOR: Record<string, string> = { idle: C.textMuted, working: C.accent, waiting: C.warn, error: C.danger };

/** Departman rengi: token vurgu renginden, indekse göre ton kaydırılarak türetilir (sabit renk yok). */
function tint(index: number, selected: boolean): THREE.Color {
  const c = new THREE.Color(C.accentDim);
  c.offsetHSL(((index * 47) % 360) / 360, -0.15, -0.05);
  if (selected) c.set(C.accent);
  return c;
}

function labelSprite(text: string): THREE.Sprite {
  const canvas = document.createElement('canvas');
  const ctx = canvas.getContext('2d')!;
  const font = '700 56px system-ui, sans-serif';
  ctx.font = font;
  const w = Math.ceil(ctx.measureText(text).width) + 48;
  canvas.width = w; canvas.height = 96;
  ctx.font = font;
  ctx.fillStyle = 'rgba(10,12,13,0.82)';
  ctx.beginPath(); ctx.roundRect(0, 8, w, 80, 18); ctx.fill();
  ctx.fillStyle = C.text; ctx.textBaseline = 'middle';
  ctx.fillText(text, 24, 50);
  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, transparent: true, depthWrite: false }));
  const h = 0.8;
  sp.scale.set((w / 96) * h, h, 1);
  return sp;
}

function disposeTree(obj: THREE.Object3D): void {
  obj.traverse((o) => {
    const m = o as THREE.Mesh;
    m.geometry?.dispose();
    const mat = m.material as THREE.Material | THREE.Material[] | undefined;
    for (const x of Array.isArray(mat) ? mat : mat ? [mat] : []) {
      (x as THREE.SpriteMaterial).map?.dispose();
      x.dispose();
    }
  });
}

export function BuildingScene(props: Props) {
  const host = useRef<HTMLDivElement>(null);
  const latest = useRef(props);
  latest.current = props;
  const ctx = useRef<{
    scene: THREE.Scene; camera: THREE.PerspectiveCamera; controls: OrbitControls;
    renderer: THREE.WebGLRenderer; content: THREE.Group; pickables: THREE.Object3D[]; avatars: THREE.Mesh[];
    fit: () => void; lastFloorCount: number;
  } | null>(null);

  // Başlatma: bir kez.
  useEffect(() => {
    const el = host.current!;
    const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: false });
    renderer.setClearColor(C.bg);
    renderer.setPixelRatio(Math.min(window.devicePixelRatio, latest.current.quality === 'high' ? 2 : 1));
    el.appendChild(renderer.domElement);
    renderer.domElement.style.display = 'block';

    const scene = new THREE.Scene();
    scene.fog = new THREE.Fog(C.bg, 40, 120);
    const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 400);
    camera.position.set(16, 12, 16);
    const controls = new OrbitControls(camera, renderer.domElement);
    controls.enableDamping = true;
    controls.maxPolarAngle = Math.PI * 0.49;
    controls.minDistance = 4; controls.maxDistance = 90;

    scene.add(new THREE.HemisphereLight(0xdfe9ee, 0x101315, 1.0));
    const sun = new THREE.DirectionalLight(0xffffff, 1.1);
    sun.position.set(14, 22, 10);
    scene.add(sun);

    const ground = new THREE.GridHelper(80, 80, C.line, C.surfaceAlt);
    ground.position.y = -0.01;
    scene.add(ground);

    const content = new THREE.Group();
    scene.add(content);

    const state = { scene, camera, controls, renderer, content, pickables: [] as THREE.Object3D[], avatars: [] as THREE.Mesh[], lastFloorCount: 0,
      fit: () => {
        const { data } = latest.current;
        const maxW = Math.max(8, ...data.floors.map((f) => f.plateCols));
        const maxD = Math.max(8, ...data.floors.map((f) => f.plateRows));
        const orders = data.floors.map((f) => f.order);
        const top = floorY(orders.length ? Math.max(...orders) + 1 : 1);
        const bottom = floorY(orders.length ? Math.min(0, ...orders) : 0);
        const mid = (top + bottom) / 2;
        const r = Math.max(maxW, maxD, top - bottom) * 1.1 + 8;
        controls.target.set(0, mid, 0);
        camera.position.set(r * 0.85, mid + r * 0.55, r * 0.85);
        controls.update();
      } };
    ctx.current = state;

    const resize = () => {
      const w = el.clientWidth || 1, h = el.clientHeight || 1;
      renderer.setSize(w, h, false);
      renderer.domElement.style.width = '100%'; renderer.domElement.style.height = '100%';
      camera.aspect = w / h; camera.updateProjectionMatrix();
    };
    const ro = new ResizeObserver(resize); ro.observe(el); resize();

    // Tıklama (sürükleme ile karışmasın).
    const ray = new THREE.Raycaster(); const mouse = new THREE.Vector2();
    let down: { x: number; y: number } | null = null;
    const onDown = (e: PointerEvent) => { down = { x: e.clientX, y: e.clientY }; };
    const onUp = (e: PointerEvent) => {
      if (!down || Math.hypot(e.clientX - down.x, e.clientY - down.y) > 5) { down = null; return; }
      down = null;
      const r = renderer.domElement.getBoundingClientRect();
      mouse.set(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1);
      ray.setFromCamera(mouse, camera);
      const hit = ray.intersectObjects(state.pickables, false)[0];
      const ud = hit?.object.userData as { kind?: string; id?: string; floorId?: string } | undefined;
      if (ud?.kind === 'department' || ud?.kind === 'room') {
        latest.current.onSelect({ kind: ud.kind, id: ud.id! });
      } else if (ud?.kind === 'floor') {
        latest.current.onFocusFloor(ud.id!);
      } else latest.current.onSelect(null);
    };
    renderer.domElement.addEventListener('pointerdown', onDown);
    renderer.domElement.addEventListener('pointerup', onUp);

    let raf = 0;
    const loop = () => {
      const tm = performance.now() / 1000;
      for (const a of state.avatars) {
        const u = a.userData as { baseY: number; working: boolean; phase: number };
        a.position.y = u.baseY + (u.working ? Math.sin(tm * 3 + u.phase) * 0.12 : 0);
        a.rotation.y = tm * (u.working ? 1.2 : 0.3) + u.phase;
      }
      controls.update(); renderer.render(scene, camera); raf = requestAnimationFrame(loop);
    };
    loop();

    return () => {
      cancelAnimationFrame(raf); ro.disconnect();
      renderer.domElement.removeEventListener('pointerdown', onDown);
      renderer.domElement.removeEventListener('pointerup', onUp);
      disposeTree(content); controls.dispose(); renderer.dispose();
      el.removeChild(renderer.domElement); ctx.current = null;
    };
  }, []);

  // Kalite değişimi.
  useEffect(() => {
    const c = ctx.current; if (!c) return;
    c.renderer.setPixelRatio(Math.min(window.devicePixelRatio, props.quality === 'high' ? 2 : 1));
    c.renderer.setSize(host.current!.clientWidth || 1, host.current!.clientHeight || 1, false);
  }, [props.quality]);

  // Görünümü sıfırla.
  useEffect(() => { ctx.current?.fit(); }, [props.resetSignal]);

  // İçerik: veri/yerleşim/seçim/odak değişince yeniden kur.
  useEffect(() => {
    const c = ctx.current; if (!c) return;
    const { data, layouts, selection, focusFloorId, quality } = props;
    for (const ch of [...c.content.children]) { c.content.remove(ch); disposeTree(ch); }
    c.pickables = []; c.avatars = [];
    const depIndex = new Map(data.departments.map((d, i) => [d.id, i]));

    for (const floor of data.floors) {
      const lay = layouts.find((l) => l.floorId === floor.id);
      const faded = focusFloorId !== null && focusFloorId !== floor.id;
      const y = floorY(floor.order);
      const g = new THREE.Group(); g.position.y = y; c.content.add(g);
      const W = floor.plateCols * S.cell, D = floor.plateRows * S.cell;

      const slab = new THREE.Mesh(
        new THREE.BoxGeometry(W, S.slabThickness, D),
        new THREE.MeshStandardMaterial({ color: C.slab, roughness: 0.85, metalness: 0.1, transparent: faded, opacity: faded ? 0.18 : 1 }),
      );
      slab.position.y = S.slabThickness / 2;
      slab.userData = { kind: 'floor', id: floor.id };
      g.add(slab); c.pickables.push(slab);

      const shell = new THREE.Mesh(
        new THREE.BoxGeometry(W, S.floorHeight - S.slabThickness, D),
        new THREE.MeshPhysicalMaterial({ color: C.glass, transparent: true, opacity: faded ? 0.02 : 0.05, roughness: 0.1, depthWrite: false }),
      );
      shell.position.y = S.slabThickness + (S.floorHeight - S.slabThickness) / 2;
      g.add(shell);
      const edges = new THREE.LineSegments(
        new THREE.EdgesGeometry(shell.geometry),
        new THREE.LineBasicMaterial({ color: focusFloorId === floor.id ? C.accent : C.line, transparent: true, opacity: faded ? 0.2 : 0.9 }),
      );
      edges.position.copy(shell.position); g.add(edges);

      const fl = labelSprite(floor.name);
      fl.position.set(-W / 2 - 1.2, S.slabThickness + 0.9, D / 2);
      g.add(fl);

      for (const p of lay?.placements ?? []) {
        const dep = data.departments.find((d) => d.id === p.id);
        const room = dep ? undefined : data.rooms.find((r) => r.id === p.id);
        const kind = dep ? 'department' : 'room';
        const name = (dep ?? room)!.name;
        const selected = selection?.id === p.id;
        const h = S.blockHeight;
        const bw = p.cols * S.cell - 0.1, bd = p.rows * S.cell - 0.1;
        const mesh = new THREE.Mesh(
          new THREE.BoxGeometry(bw, h, bd),
          new THREE.MeshStandardMaterial({
            color: dep ? tint(depIndex.get(p.id) ?? 0, selected) : selected ? new THREE.Color(C.accent) : new THREE.Color(C.blockRoom).offsetHSL(0, 0, 0.06),
            roughness: 0.6, metalness: 0.25,
            emissive: selected ? C.accent : '#000000', emissiveIntensity: selected ? 0.3 : 0,
            transparent: faded, opacity: faded ? 0.12 : 1,
          }),
        );
        mesh.position.set(
          (p.col + p.cols / 2 - floor.plateCols / 2) * S.cell,
          S.slabThickness + h / 2,
          (p.row + p.rows / 2 - floor.plateRows / 2) * S.cell,
        );
        mesh.userData = { kind, id: p.id };
        g.add(mesh); c.pickables.push(mesh);

        if (quality === 'high') {
          const line = new THREE.LineSegments(
            new THREE.EdgesGeometry(mesh.geometry),
            new THREE.LineBasicMaterial({ color: selected ? C.accent : dep ? C.accentDim : C.line, transparent: true, opacity: faded ? 0.1 : 0.9 }),
          );
          line.position.copy(mesh.position); g.add(line);
        }
        if (!faded) {
          const people = data.staff.filter((x) => (dep ? x.departmentId === p.id && !x.roomId : x.roomId === p.id));
          const perRow = Math.max(1, Math.floor(bw / 0.7));
          people.slice(0, 24).forEach((x, i) => {
            const geo = x.kind === 'ai' ? new THREE.OctahedronGeometry(0.28) : new THREE.SphereGeometry(0.26, 16, 12);
            const col = new THREE.Color(STATUS_COLOR[x.status] ?? C.textMuted);
            const av = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({
              color: col, emissive: col, emissiveIntensity: x.status === 'idle' ? 0.1 : 0.55, roughness: 0.4,
            }));
            const cx = (i % perRow) - (Math.min(people.length, perRow) - 1) / 2;
            const cz = Math.floor(i / perRow) - 0.5;
            const baseY = S.slabThickness + h + 0.45;
            av.position.set(mesh.position.x + cx * 0.7, baseY, mesh.position.z + cz * 0.7);
            av.userData = { kind, id: p.id, baseY, working: x.status === 'working', phase: i * 1.3 };
            g.add(av); c.pickables.push(av); c.avatars.push(av);
          });
          const sp = labelSprite(name);
          sp.position.set(mesh.position.x, S.slabThickness + h + 1.5, mesh.position.z);
          g.add(sp);
        }
      }
    }

    // Kat sayısı değişince kamerayı yeniden yerleştir; odak katı hedefe al.
    if (data.floors.length !== c.lastFloorCount) { c.lastFloorCount = data.floors.length; c.fit(); }
    if (focusFloorId) {
      const f = data.floors.find((x) => x.id === focusFloorId);
      if (f) c.controls.target.y = floorY(f.order) + S.floorHeight / 2;
    }
  }, [props.data, props.layouts, props.selection, props.focusFloorId, props.quality]);

  return <div ref={host} className="scene-host" />;
}
