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

function splitWords(text: string): string[] {
  return text.split(/(\s+)/).filter((part) => part.length > 0)
}

export function BeatsSection() {
  const rootRef = useRef<HTMLElement>(null)
  const reducedMotion = usePrefersReducedMotion()

  useGSAP(
    () => {
      if (reducedMotion || !rootRef.current) {
        return
      }

      const root = rootRef.current
      const wash = root.querySelector('[data-beats-wash]')
      const beats = root.querySelectorAll<HTMLElement>('[data-beat]')
      const scrub = Number.parseFloat(
        getComputedStyle(document.documentElement).getPropertyValue('--motion-scrub'),
      ) || 0.6

      if (wash) {
        gsap.fromTo(
          wash,
          { yPercent: -12, opacity: 0.35 },
          {
            yPercent: 18,
            opacity: 0.85,
            ease: 'none',
            scrollTrigger: {
              trigger: root,
              start: 'top bottom',
              end: 'bottom top',
              scrub,
            },
          },
        )
      }

      beats.forEach((beat) => {
        const eyebrow = beat.querySelector('[data-beat-eyebrow]')
        const titleWords = beat.querySelectorAll('[data-beat-word]')
        const lede = beat.querySelector('[data-beat-lede]')
        const rule = beat.querySelector('[data-beat-rule]')

        gsap.set([eyebrow, lede], { opacity: 0, y: 40 })
        gsap.set(titleWords, { opacity: 0, y: 28, filter: 'blur(6px)' })
        gsap.set(rule, { opacity: 0, scaleX: 0.15 })

        const tl = gsap.timeline({
          scrollTrigger: {
            trigger: beat,
            start: 'top 82%',
            end: 'top 28%',
            scrub,
          },
        })

        tl.to(eyebrow, { opacity: 1, y: 0, ease: 'none', duration: 0.35 })
          .to(rule, { opacity: 1, scaleX: 1, ease: 'none', duration: 0.3 }, 0.1)
          .to(
            titleWords,
            {
              opacity: 1,
              y: 0,
              filter: 'blur(0px)',
              stagger: 0.045,
              ease: 'none',
              duration: 0.55,
            },
            0.18,
          )
          .to(lede, { opacity: 1, y: 0, ease: 'none', duration: 0.4 }, 0.45)
      })
    },
    { dependencies: [reducedMotion], scope: rootRef },
  )

  return (
    <section className="beats" ref={rootRef} aria-label="How Sunscorch plays">
      <div className="beats-wash" data-beats-wash aria-hidden="true" />
      {BEATS.map((beat) => (
        <article key={beat.id} className="beat" data-beat id={beat.id}>
          <p className="beat-eyebrow" data-beat-eyebrow>
            {beat.eyebrow}
          </p>
          <div className="beat-rule" data-beat-rule />
          <h2 className="beat-title" data-beat-title>
            {splitWords(beat.title).map((part, index) =>
              /^\s+$/.test(part) ? (
                <span key={`${beat.id}-space-${index}`}>{' '}</span>
              ) : (
                <span key={`${beat.id}-word-${index}`} className="beat-word" data-beat-word>
                  {part}
                </span>
              ),
            )}
          </h2>
          <p className="beat-lede" data-beat-lede>
            {beat.lede}
          </p>
        </article>
      ))}
    </section>
  )
}
