import { Canvas, useFrame } from '@react-three/fiber'
import { useMemo, useRef } from 'react'
import type { Mesh, MeshStandardMaterial, PerspectiveCamera } from 'three'

type DuneFieldProps = {
  reducedMotion: boolean
}

function DuneField({ reducedMotion }: DuneFieldProps) {
  const meshRef = useRef<Mesh>(null)
  const sunRef = useRef<Mesh>(null)
  const baseCamera = useMemo(() => ({ x: 0, y: 0.6, z: 5.5 }), [])

  useFrame((state) => {
    if (reducedMotion) {
      return
    }

    const t = state.clock.getElapsedTime()
    const camera = state.camera as PerspectiveCamera

    camera.position.x = baseCamera.x + Math.sin(t * 0.11) * 0.18
    camera.position.y = baseCamera.y + Math.cos(t * 0.08) * 0.09
    camera.position.z = baseCamera.z + Math.sin(t * 0.05) * 0.12
    camera.lookAt(0.2, 0.1, -2)

    if (meshRef.current) {
      meshRef.current.rotation.z = Math.sin(t * 0.08) * 0.03
      meshRef.current.position.y = -1.4 + Math.sin(t * 0.2) * 0.05
    }

    if (sunRef.current) {
      sunRef.current.position.y = 2.4 + Math.sin(t * 0.15) * 0.08
      const material = sunRef.current.material as MeshStandardMaterial
      material.emissiveIntensity = 0.7 + (Math.sin(t * 0.85) * 0.5 + 0.5) * 0.45
      const pulse = 1 + Math.sin(t * 0.85) * 0.035
      sunRef.current.scale.setScalar(pulse)
    }
  })

  return (
    <>
      <color attach="background" args={['#1a120c']} />
      <ambientLight intensity={0.35} color="#d4a574" />
      <directionalLight position={[4, 6, 2]} intensity={1.4} color="#f2c14e" />
      <mesh ref={sunRef} position={[3.2, 2.4, -6]}>
        <sphereGeometry args={[1.35, 32, 32]} />
        <meshStandardMaterial
          color="#e8a045"
          emissive="#b87333"
          emissiveIntensity={0.85}
          roughness={0.45}
        />
      </mesh>
      <mesh ref={meshRef} position={[0, -1.4, -1]} rotation={[-0.55, 0.15, 0.05]}>
        <planeGeometry args={[18, 10, 48, 24]} />
        <meshStandardMaterial color="#3d2a1c" roughness={0.92} metalness={0.08} />
      </mesh>
      <mesh position={[-2.5, -0.6, 0.5]} rotation={[-0.4, 0.4, -0.1]}>
        <planeGeometry args={[10, 5, 24, 12]} />
        <meshStandardMaterial color="#b87333" roughness={0.85} metalness={0.2} />
      </mesh>
    </>
  )
}

type HeroSceneProps = {
  reducedMotion?: boolean
}

export default function HeroScene({ reducedMotion = false }: HeroSceneProps) {
  if (reducedMotion) {
    return null
  }

  return (
    <div className="hero-scene" aria-hidden="true">
      <Canvas
        dpr={[1, 1.5]}
        camera={{ position: [0, 0.6, 5.5], fov: 42 }}
        gl={{ antialias: true, alpha: true }}
      >
        <DuneField reducedMotion={reducedMotion} />
      </Canvas>
    </div>
  )
}
