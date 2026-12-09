import { useGSAP } from '@gsap/react'
import gsap from 'gsap'
import { lazy, Suspense, useRef } from 'react'
import { Link } from 'react-router-dom'
import { usePrefersReducedMotion } from '../hooks/usePrefersReducedMotion'

const HeroScene = lazy(() => import('./HeroScene'))

export function Hero() {
  const rootRef = useRef<HTMLElement>(null)
  const reducedMotion = usePrefersReducedMotion()

  useGSAP(
    () => {
      if (reducedMotion || !rootRef.current) {
        return
      }
      const targets = rootRef.current.querySelectorAll('[data-hero-animate]')
      gsap.fromTo(
        targets,
        { y: 28, opacity: 0 },
        {
          y: 0,
          opacity: 1,
          duration: 0.9,
          stagger: 0.12,
          ease: 'power2.out',
        },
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
      <div className="hero-content">
        <p className="hero-brand" data-hero-animate>
          Sunscorch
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
