import { useGSAP } from '@gsap/react'
import gsap from 'gsap'
import { lazy, Suspense, useRef } from 'react'
import { Link } from 'react-router-dom'
import { usePrefersReducedMotion } from '../hooks/usePrefersReducedMotion'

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

      const tl = gsap.timeline({ defaults: { ease: 'power2.out' } })
      tl.from(letters, {
        y: 36,
        opacity: 0,
        rotateX: -40,
        duration: 0.7,
        stagger: 0.045,
      }).from(
        copy,
        {
          y: 24,
          opacity: 0,
          duration: 0.85,
          stagger: 0.12,
        },
        '-=0.35',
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
      <div className="hero-wash" />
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
          <a className="btn btn-primary" href="#wishlist">
            Join the waitlist
          </a>
          <Link className="btn btn-ghost" to="/redeem">
            Redeem a code
          </Link>
        </div>
      </div>
    </section>
  )
}
