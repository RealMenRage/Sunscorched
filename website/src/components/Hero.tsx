import { useGSAP } from '@gsap/react'
import gsap from 'gsap'
import { lazy, Suspense, useRef } from 'react'
import { usePrefersReducedMotion } from '../hooks/usePrefersReducedMotion'
import { MagneticButton } from './MagneticButton'

const HeroScene = lazy(() => import('./HeroScene'))

const BRAND = 'Sunscorch'

export function Hero() {
  const rootRef = useRef<HTMLElement>(null)
  const reducedMotion = usePrefersReducedMotion()

  useGSAP(
    () => {
      if (reducedMotion || !rootRef.current) {
        return
      }

      const letters = rootRef.current.querySelectorAll('[data-brand-letter]')
      const copy = rootRef.current.querySelectorAll('[data-hero-animate]')
      const ctas = rootRef.current.querySelectorAll('.hero-ctas .btn')

      gsap.set(letters, {
        y: 56,
        opacity: 0,
        rotateX: -55,
        filter: 'blur(10px)',
        transformOrigin: '50% 80%',
      })
      gsap.set(copy, { y: 36, opacity: 0 })
      gsap.set(ctas, { scale: 0.92, opacity: 0 })

      const tl = gsap.timeline({ defaults: { ease: 'expo.out' } })

      tl.to(letters, {
        y: 0,
        opacity: 1,
        rotateX: 0,
        filter: 'blur(0px)',
        duration: 1.35,
        stagger: 0.055,
        ease: 'power4.out',
      })
        .to(
          copy,
          {
            y: 0,
            opacity: 1,
            duration: 1.1,
            stagger: 0.16,
            ease: 'power4.out',
          },
          '-=0.75',
        )
        .to(
          ctas,
          {
            scale: 1,
            opacity: 1,
            duration: 0.9,
            stagger: 0.1,
            ease: 'expo.out',
          },
          '-=0.65',
        )
    },
    { dependencies: [reducedMotion], scope: rootRef },
  )

  return (
    <section className="hero" ref={rootRef} aria-label="Sunscorch hero">
      {!reducedMotion ? (
        <Suspense fallback={null}>
          <HeroScene />
        </Suspense>
      ) : null}
      <div className="hero-wash" data-hero-wash />
      <div className="hero-shimmer" aria-hidden="true" />
      <div className="hero-haze" aria-hidden="true" />
      <div className="hero-content">
        <p className="hero-brand" aria-label={BRAND}>
          {BRAND.split('').map((char, index) => (
            <span
              key={`${char}-${index}`}
              className="hero-brand-letter"
              data-brand-letter
              aria-hidden="true"
            >
              {char}
            </span>
          ))}
        </p>
        <h1 className="hero-headline" data-hero-animate>
          Forge heat into an outpost that lasts.
        </h1>
        <p className="hero-lede" data-hero-animate>
          A one-handed desert strategy game of rigs, raids, and hard-won shade.
        </p>
        <div className="hero-ctas" data-hero-animate>
          <MagneticButton className="btn btn-primary" href="#wishlist">
            Join the waitlist
          </MagneticButton>
          <MagneticButton as="link" className="btn btn-ghost" to="/redeem" strength={0.22}>
            Redeem a code
          </MagneticButton>
        </div>
      </div>
    </section>
  )
}
