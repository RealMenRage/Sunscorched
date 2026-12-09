import gsap from 'gsap'
import { ScrollTrigger } from 'gsap/ScrollTrigger'
import Lenis from 'lenis'
import { useEffect, useRef } from 'react'
import { usePrefersReducedMotion } from './usePrefersReducedMotion'

gsap.registerPlugin(ScrollTrigger)

export type SmoothScrollApi = {
  lenis: Lenis | null
  scrollY: number
  progress: number
}

const scrollState: SmoothScrollApi = {
  lenis: null,
  scrollY: 0,
  progress: 0,
}

/** Shared scroll read for Three / parallax without React re-renders. */
export function getScrollState(): Readonly<SmoothScrollApi> {
  return scrollState
}

/**
 * Lenis + GSAP ticker sync (Cobble-style). Disabled when prefers-reduced-motion.
 */
export function useSmoothScroll(): void {
  const reducedMotion = usePrefersReducedMotion()
  const lenisRef = useRef<Lenis | null>(null)

  useEffect(() => {
    if (reducedMotion) {
      scrollState.lenis = null
      scrollState.scrollY = window.scrollY
      scrollState.progress = 0
      return
    }

    const lenis = new Lenis({
      duration: 1.15,
      easing: (t) => Math.min(1, 1.001 - Math.pow(2, -10 * t)),
      smoothWheel: true,
      touchMultiplier: 1.4,
    })

    lenisRef.current = lenis
    scrollState.lenis = lenis

    lenis.on('scroll', (instance) => {
      scrollState.scrollY = instance.scroll
      scrollState.progress = instance.progress
      ScrollTrigger.update()
    })

    const onTick = (time: number) => {
      lenis.raf(time * 1000)
    }

    gsap.ticker.add(onTick)
    gsap.ticker.lagSmoothing(0)

    ScrollTrigger.refresh()

    return () => {
      gsap.ticker.remove(onTick)
      lenis.destroy()
      lenisRef.current = null
      scrollState.lenis = null
      gsap.ticker.lagSmoothing(500, 33)
    }
  }, [reducedMotion])
}
