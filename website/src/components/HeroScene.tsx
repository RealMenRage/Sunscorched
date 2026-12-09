import { Canvas, useFrame } from '@react-three/fiber'
import { useEffect, useMemo, useRef, useState } from 'react'
import type { Mesh, MeshStandardMaterial, PerspectiveCamera } from 'three'
import { getScrollState } from '../hooks/useSmoothScroll'

type ThemePalette = {
  bg: string
  dust: string
  amber: string
  copper: string
  sandRidge: string
}

const FALLBACK_PALETTE: ThemePalette = {
  bg: '#1a120c',
  dust: '#d4a574',
  amber: '#e8a045',
  copper: '#b87333',
  sandRidge: '#3d2a1c',
}

function readPalette(): ThemePalette {
  if (typeof document === 'undefined') {
    return FALLBACK_PALETTE
  }

  const styles = getComputedStyle(document.documentElement)
  const pick = (name: keyof ThemePalette, cssVar: string): string =>
    styles.getPropertyValue(cssVar).trim() || FALLBACK_PALETTE[name]

  return {
    bg: pick('bg', '--sand-deep'),
    dust: pick('dust', '--dust'),
    amber: pick('amber', '--amber'),
    copper: pick('copper', '--copper'),
    sandRidge: pick('sandRidge', '--sand-ridge'),
  }
}

function useThemePalette(): ThemePalette {
  const [palette, setPalette] = useState<ThemePalette>(() => readPalette())

  useEffect(() => {
    const sync = () => setPalette(readPalette())
    sync()

    const observer = new MutationObserver(sync)
    observer.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ['data-theme'],
    })

    return () => observer.disconnect()
  }, [])

  return palette
}

type DuneFieldProps = {
  reducedMotion: boolean
  palette: ThemePalette
}

function damp(current: number, target: number, lambda: number, dt: number): number {
  return current + (target - current) * (1 - Math.exp(-lambda * dt))
}

function DuneField({ reducedMotion, palette }: DuneFieldProps) {
  const meshRef = useRef<Mesh>(null)
  const sunRef = useRef<Mesh>(null)
  const scrollDrive = useRef({ x: 0, y: 0, z: 0, sunY: 0 })
  const baseCamera = useMemo(() => ({ x: 0, y: 0.6, z: 5.5 }), [])

  useFrame((state, delta) => {
    if (reducedMotion) {
      return
    }

    const t = state.clock.getElapsedTime()
    const camera = state.camera as PerspectiveCamera
    const scrollY = getScrollState().scrollY
    const heroProgress = Math.min(1, Math.max(0, scrollY / Math.max(window.innerHeight * 0.9, 1)))

    const targetX = baseCamera.x + Math.sin(t * 0.09) * 0.14 + heroProgress * 0.55
    const targetY = baseCamera.y + Math.cos(t * 0.06) * 0.07 - heroProgress * 0.45
    const targetZ = baseCamera.z + Math.sin(t * 0.04) * 0.1 + heroProgress * 0.9
    const targetSunY = 2.4 + Math.sin(t * 0.12) * 0.05 - heroProgress * 0.85

    const drive = scrollDrive.current
    const dt = Math.min(delta, 0.05)
    drive.x = damp(drive.x, targetX, 3.2, dt)
    drive.y = damp(drive.y, targetY, 3.2, dt)
    drive.z = damp(drive.z, targetZ, 2.8, dt)
    drive.sunY = damp(drive.sunY, targetSunY, 2.4, dt)

    camera.position.x = drive.x
    camera.position.y = drive.y
    camera.position.z = drive.z
    camera.lookAt(0.2 + heroProgress * 0.15, 0.1 - heroProgress * 0.2, -2)

    if (meshRef.current) {
      meshRef.current.rotation.z = Math.sin(t * 0.06) * 0.025 + heroProgress * 0.04
      meshRef.current.position.y = -1.4 + Math.sin(t * 0.15) * 0.04 - heroProgress * 0.2
    }

    if (sunRef.current) {
      sunRef.current.position.y = drive.sunY
      sunRef.current.position.x = 3.2 - heroProgress * 0.6
      const material = sunRef.current.material as MeshStandardMaterial
      material.emissiveIntensity = 0.65 + (Math.sin(t * 0.7) * 0.5 + 0.5) * 0.35 + heroProgress * 0.2
      const pulse = 1 + Math.sin(t * 0.7) * 0.028
      sunRef.current.scale.setScalar(pulse)
    }
  })

  return (
    <>
      <color attach="background" args={[palette.bg]} />
      <ambientLight intensity={0.35} color={palette.dust} />
      <directionalLight position={[4, 6, 2]} intensity={1.4} color={palette.amber} />
      <mesh ref={sunRef} position={[3.2, 2.4, -6]}>
        <sphereGeometry args={[1.35, 32, 32]} />
        <meshStandardMaterial
          color={palette.amber}
          emissive={palette.copper}
          emissiveIntensity={0.85}
          roughness={0.45}
        />
      </mesh>
      <mesh ref={meshRef} position={[0, -1.4, -1]} rotation={[-0.55, 0.15, 0.05]}>
        <planeGeometry args={[18, 10, 48, 24]} />
        <meshStandardMaterial color={palette.sandRidge} roughness={0.92} metalness={0.08} />
      </mesh>
      <mesh position={[-2.5, -0.6, 0.5]} rotation={[-0.4, 0.4, -0.1]}>
        <planeGeometry args={[10, 5, 24, 12]} />
        <meshStandardMaterial color={palette.copper} roughness={0.85} metalness={0.2} />
      </mesh>
    </>
  )
}

type HeroSceneProps = {
  reducedMotion?: boolean
}

export default function HeroScene({ reducedMotion = false }: HeroSceneProps) {
  const palette = useThemePalette()

  if (reducedMotion) {
    return null
  }

  return (
    <div className="hero-scene" aria-hidden="true">
      <Canvas
        key={palette.bg}
        dpr={[1, 1.5]}
        camera={{ position: [0, 0.6, 5.5], fov: 42 }}
        gl={{ antialias: true, alpha: true }}
      >
        <DuneField reducedMotion={reducedMotion} palette={palette} />
      </Canvas>
    </div>
  )
}
