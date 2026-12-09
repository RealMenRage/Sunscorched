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

      gsap.set(nav, {
        backgroundColor: 'rgba(26, 18, 12, 0)',
        backdropFilter: 'blur(0px)',
        borderColor: 'rgba(184, 115, 51, 0)',
      })

      gsap.to(nav, {
        backgroundColor: 'rgba(26, 18, 12, 0.55)',
        backdropFilter: 'blur(12px)',
        borderColor: 'rgba(184, 115, 51, 0.28)',
        ease: 'none',
        scrollTrigger: {
          start: 0,
          end: 220,
          scrub: 0.5,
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
            scrub: 0.5,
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
        <Link to="/redeem">Redeem</Link>
        <Link to="/account/delete">Account</Link>
      </nav>
    </header>
  )
}
