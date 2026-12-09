import { useGSAP } from '@gsap/react'
import gsap from 'gsap'
import { ScrollTrigger } from 'gsap/ScrollTrigger'
import { useRef } from 'react'
import { Link } from 'react-router-dom'
import { usePrefersReducedMotion } from '../hooks/usePrefersReducedMotion'

gsap.registerPlugin(ScrollTrigger)

export function SiteNav() {
  const rootRef = useRef<HTMLElement>(null)
  const reducedMotion = usePrefersReducedMotion()

  useGSAP(
    () => {
      if (reducedMotion || !rootRef.current) {
        return
      }

      const nav = rootRef.current

      const scrub = Number.parseFloat(
        getComputedStyle(document.documentElement).getPropertyValue('--motion-scrub'),
      ) || 0.6

      gsap.set(nav, {
        backgroundColor: 'transparent',
        backdropFilter: 'blur(0px)',
        borderColor: 'transparent',
      })

      gsap.to(nav, {
        backgroundColor: 'color-mix(in srgb, var(--sand-deep) 70%, transparent)',
        backdropFilter: 'blur(12px)',
        borderColor: 'color-mix(in srgb, var(--copper) 35%, transparent)',
        ease: 'none',
        scrollTrigger: {
          start: 0,
          end: 220,
          scrub,
        },
      })

      gsap.fromTo(
        nav,
        { opacity: 0.72 },
        {
          opacity: 1,
          ease: 'none',
          scrollTrigger: {
            start: 0,
            end: 160,
            scrub,
          },
        },
      )
    },
    { dependencies: [reducedMotion], scope: rootRef },
  )

  return (
    <header className="site-nav" ref={rootRef}>
      <Link className="nav-brand" to="/">
        Sunscorch
      </Link>
      <nav className="nav-links" aria-label="Primary">
        <Link to="/review">Versions</Link>
        <Link to="/redeem">Redeem</Link>
        <Link to="/account/delete">Account</Link>
      </nav>
    </header>
  )
}
