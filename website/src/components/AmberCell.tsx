// 3D amber cell: drag to rotate, drops in with a bounce and squash, idles with a slow spin and glow pulse.
// Lazy-loaded chunk (three + react-three-fiber). Stops rendering when off-screen, hidden, or motion is paused.
// Drag/drop/squash physics adapted from the Cobble site, which adapted portions of the
// Huggo Tape Template by Kedhareswer Naidu (MIT License). https://kedhar.pages.dev
import { useEffect, useMemo, useRef, useState } from 'react';
import { Canvas, useFrame, useThree } from '@react-three/fiber';
import * as THREE from 'three';

type Colors = { core: string; glow: string; slab: string; edge: string; light: string };
type Ctl = { tX: number; tY: number; vY: number; dragging: boolean; kick?: () => void };

function crystalGeometry() {
  // Hexagonal prism with pointed ends, slightly irregular so flat shading reads as cut facets.
  const prism = new THREE.CylinderGeometry(0.62, 0.7, 1.5, 6, 1);
  const top = new THREE.ConeGeometry(0.62, 0.8, 6, 1);
  top.translate(0, 1.15, 0);
  const bot = new THREE.ConeGeometry(0.7, 0.6, 6, 1);
  bot.rotateX(Math.PI);
  bot.translate(0, -1.05, 0);
  const parts = [prism, top, bot].map((g) => g.toNonIndexed());
  const merged = new THREE.BufferGeometry();
  const pos: number[] = [];
  parts.forEach((g) => pos.push(...(g.getAttribute('position').array as Float32Array)));
  merged.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  merged.computeVertexNormals();
  parts.forEach((g) => g.dispose());
  [prism, top, bot].forEach((g) => g.dispose());
  return merged;
}

function Scene({ colors, dropKey, still, ctl }: { colors: Colors; dropKey: number; still: boolean; ctl: React.RefObject<Ctl> }) {
  const pivot = useRef<THREE.Group>(null);
  const shadow = useRef<THREE.Mesh>(null);
  const core = useRef<THREE.MeshStandardMaterial>(null);
  const glow = useRef<THREE.PointLight>(null);
  const invalidate = useThree((s) => s.invalidate);
  useEffect(() => { ctl.current!.kick = invalidate; }, [ctl, invalidate]);
  const sim = useRef({ rotX: 0.25, rotY: 0.6, y: 0, vy: 0, squash: 0, dropping: false, t: 0 });

  const geo = useMemo(crystalGeometry, []);
  const edges = useMemo(() => new THREE.EdgesGeometry(geo, 20), [geo]);
  const shards = useMemo(() => {
    const g = crystalGeometry();
    g.scale(0.32, 0.32, 0.32);
    return g;
  }, []);
  const shadowTex = useMemo(() => {
    const c = document.createElement('canvas');
    c.width = c.height = 64;
    const g = c.getContext('2d')!;
    const grad = g.createRadialGradient(32, 32, 2, 32, 32, 30);
    grad.addColorStop(0, 'rgba(20,10,4,.45)');
    grad.addColorStop(1, 'rgba(20,10,4,0)');
    g.fillStyle = grad;
    g.fillRect(0, 0, 64, 64);
    return new THREE.CanvasTexture(c);
  }, []);

  useEffect(() => () => { geo.dispose(); edges.dispose(); shards.dispose(); shadowTex.dispose(); }, [geo, edges, shards, shadowTex]);

  useEffect(() => {
    if (dropKey === 0 || still) return;
    const s = sim.current;
    s.y = 5; s.vy = 0; s.dropping = true;
    invalidate();
  }, [dropKey, still, invalidate]);

  useFrame((_, delta) => {
    const s = sim.current, c = ctl.current!;
    const dt = Math.min(0.05, delta || 0.016);
    s.t += dt;
    if (!c.dragging) {
      c.tY += c.vY; c.vY *= 0.93;
      if (!still && Math.abs(c.vY) < 0.0005) c.tY += dt * 0.35;
    }
    const k = 1 - Math.exp(-dt * 9);
    s.rotY += (c.tY - s.rotY) * k;
    s.rotX += (c.tX - s.rotX) * k;
    if (s.dropping) {
      s.vy -= 26 * dt; s.y += s.vy * dt;
      if (s.y <= 0) {
        s.y = 0;
        if (s.vy < -2.2) { s.squash = Math.min(0.28, -s.vy * 0.03); s.vy = -s.vy * 0.42; } else { s.vy = 0; s.dropping = false; }
      }
    }
    s.squash *= Math.exp(-dt * 9);
    const p = pivot.current!;
    const bob = still ? 0 : Math.sin(s.t * 1.6) * 0.06;
    p.position.y = s.y + bob;
    p.scale.set(1 + s.squash * 0.5, 1 - s.squash, 1 + s.squash * 0.5);
    p.rotation.set(s.rotX, s.rotY, 0);
    const sc = Math.max(0.55, 1 - s.y * 0.1);
    shadow.current!.scale.set(sc, sc, 1);
    const pulse = still ? 0.9 : 0.75 + Math.sin(s.t * 2.2) * 0.25;
    core.current!.emissiveIntensity = pulse;
    glow.current!.intensity = 6 * pulse;
    // Keep rendering only while something moves.
    if (!still || c.dragging || s.dropping || Math.abs(c.tY - s.rotY) > 0.0005 || Math.abs(c.vY) > 0.0005 || s.squash > 0.001) invalidate();
  });

  return (
    <>
      <ambientLight intensity={0.7} color={colors.light} />
      <directionalLight position={[3, 6, 5]} intensity={1.6} color={colors.light} />
      <directionalLight position={[-4, 2, -3]} intensity={0.6} color={colors.edge} />
      <group ref={pivot}>
        <pointLight ref={glow} color={colors.glow} distance={6} decay={1.4} />
        <mesh geometry={geo}>
          <meshStandardMaterial ref={core} color={colors.core} emissive={colors.glow} emissiveIntensity={0.8} flatShading roughness={0.25} metalness={0.05} transparent opacity={0.94} />
        </mesh>
        <lineSegments geometry={edges}>
          <lineBasicMaterial color={colors.edge} />
        </lineSegments>
        <mesh geometry={shards} position={[0.95, -0.55, 0.2]} rotation={[0.3, 0.2, -0.6]}>
          <meshStandardMaterial color={colors.core} emissive={colors.glow} emissiveIntensity={0.6} flatShading />
        </mesh>
        <mesh geometry={shards} position={[-0.9, -0.7, -0.15]} rotation={[-0.2, 0.5, 0.7]}>
          <meshStandardMaterial color={colors.core} emissive={colors.glow} emissiveIntensity={0.6} flatShading />
        </mesh>
      </group>
      <mesh position={[0, -1.62, 0]}>
        <cylinderGeometry args={[1.9, 2.05, 0.28, 6]} />
        <meshStandardMaterial color={colors.slab} flatShading roughness={0.15} metalness={0.1} />
      </mesh>
      <mesh ref={shadow} position={[0, -1.47, 0]} rotation={[-Math.PI / 2, 0, 0]}>
        <planeGeometry args={[3.4, 3.4]} />
        <meshBasicMaterial map={shadowTex} transparent depthWrite={false} />
      </mesh>
    </>
  );
}

export default function AmberCell({ colors, dropKey, still }: { colors: Colors; dropKey: number; still: boolean }) {
  const wrap = useRef<HTMLDivElement>(null);
  const ctl = useRef<Ctl>({ tX: 0.25, tY: 0.6, vY: 0, dragging: false });
  const [visible, setVisible] = useState(true);
  const last = useRef({ x: 0, y: 0 });

  useEffect(() => {
    const el = wrap.current;
    if (!el) return;
    const io = new IntersectionObserver((e) => setVisible(e[0].isIntersecting && !document.hidden));
    io.observe(el);
    const vis = () => setVisible(!document.hidden);
    document.addEventListener('visibilitychange', vis);
    return () => { io.disconnect(); document.removeEventListener('visibilitychange', vis); };
  }, []);
  useEffect(() => { if (visible) requestAnimationFrame(() => ctl.current.kick?.()); }, [visible, still]);

  const onDown = (e: React.PointerEvent) => {
    ctl.current.dragging = true; ctl.current.vY = 0;
    last.current = { x: e.clientX, y: e.clientY };
    try { (e.currentTarget as HTMLElement).setPointerCapture(e.pointerId); } catch { /* ignore */ }
    ctl.current.kick?.();
  };
  const onMove = (e: React.PointerEvent) => {
    const c = ctl.current;
    if (!c.dragging) return;
    const dx = e.clientX - last.current.x, dy = e.clientY - last.current.y;
    last.current = { x: e.clientX, y: e.clientY };
    c.tY += dx * 0.011; c.vY = dx * 0.004;
    if (e.pointerType !== 'touch') c.tX = Math.max(-1.1, Math.min(1.1, c.tX + dy * 0.008));
    c.kick?.();
  };
  const onUp = () => { ctl.current.dragging = false; };
  const onKey = (e: React.KeyboardEvent) => {
    const m: Record<string, [number, number]> = { ArrowLeft: [-0.35, 0], ArrowRight: [0.35, 0], ArrowUp: [0, -0.2], ArrowDown: [0, 0.2] };
    const d = m[e.key];
    if (!d) return;
    e.preventDefault();
    const c = ctl.current;
    c.tY += d[0]; c.tX = Math.max(-1.1, Math.min(1.1, c.tX + d[1]));
    c.kick?.();
  };

  return (
    <div
      ref={wrap}
      className="cell-canvas"
      tabIndex={0}
      role="img"
      aria-label="3D amber cell crystal. Drag or use arrow keys to rotate."
      onPointerDown={onDown}
      onPointerMove={onMove}
      onPointerUp={onUp}
      onPointerCancel={onUp}
      onKeyDown={onKey}
    >
      <Canvas
        frameloop={visible ? 'demand' : 'never'}
        dpr={[1, 2]}
        camera={{ fov: 32, position: [0, 1.2, 8.4] }}
        gl={{ antialias: true, alpha: true, powerPreference: 'low-power' }}
        onCreated={({ camera }) => camera.lookAt(0, -0.2, 0)}
      >
        <Scene colors={colors} dropKey={dropKey} still={still} ctl={ctl} />
      </Canvas>
    </div>
  );
}
