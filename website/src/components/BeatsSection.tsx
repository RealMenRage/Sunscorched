import { useGSAP } from '@gsap/react'
import gsap from 'gsap'
import { ScrollTrigger } from 'gsap/ScrollTrigger'
import { useRef } from 'react'
import { usePrefersReducedMotion } from '../hooks/usePrefersReducedMotion'

gsap.registerPlugin(ScrollTrigger)

const BEATS = [
  {
    id: 'expedition',
    eyebrow: 'Expedition',
    title: 'Push past the ridge before the sun breaks you.',
    lede: 'Send a run into heat and hazard. Timing and route matter more than raw force.',
  },
  {
    id: 'outpost',
    eyebrow: 'Outpost',
    title: 'Hold shade. Grow the yard. Keep the rigs alive.',
    lede: 'Build the base that funds every next push — storage, defenses, and quiet work between raids.',
  },
  {
    id: 'clan',
    eyebrow: 'Clan',
    title: 'Ride with a crew or stand alone against the waste.',
    lede: 'Share pressure, split spoils, and mark territory when rival crews close in.',
  },
] as const

export function BeatsSection() {
  const rootRef = useRef<HTMLElement>(null)
  const reducedMotion = usePrefersReducedMotion()

  useGSAP(
    () => {
      if (reducedMotion || !rootRef.current) {
        return
      }

      const beats = rootRef.current.querySelectorAll<HTMLElement>('[data-beat]')
      beats.forEach((beat) => {
        const eyebrow = beat.querySelector('[data-beat-eyebrow]')
        const title = beat.querySelector('[data-beat-title]')
        const lede = beat.querySelector('[data-beat-lede]')
        const rule = beat.querySelector('[data-beat-rule]')

        gsap.set([eyebrow, title, lede], { opacity: 0, y: 32 })
        gsap.set(rule, { opacity: 0, y: 16, scaleX: 0.2 })

        const tl = gsap.timeline({
          scrollTrigger: {
            trigger: beat,
            start: 'top 78%',
            end: 'top 35%',
            toggleActions: 'play none none reverse',
          },
        })

        tl.to(eyebrow, { opacity: 1, y: 0, duration: 0.55, ease: 'power2.out' })
          .to(rule, { opacity: 1, y: 0, scaleX: 1, duration: 0.45, ease: 'power2.out' }, '-=0.25')
          .to(title, { opacity: 1, y: 0, duration: 0.7, ease: 'power2.out' }, '-=0.2')
          .to(lede, { opacity: 1, y: 0, duration: 0.65, ease: 'power2.out' }, '-=0.35')
      })
    },
    { dependencies: [reducedMotion], scope: rootRef },
  )

  return (
    <section className="beats" ref={rootRef} aria-label="How Sunscorch plays">
      {BEATS.map((beat) => (
        <article key={beat.id} className="beat" data-beat id={beat.id}>
          <p className="beat-eyebrow" data-beat-eyebrow>
            {beat.eyebrow}
          </p>
          <div className="beat-rule" data-beat-rule />
          <h2 className="beat-title" data-beat-title>
            {beat.title}
          </h2>
          <p className="beat-lede" data-beat-lede>
            {beat.lede}
          </p>
        </article>
      ))}
    </section>
  )
}
