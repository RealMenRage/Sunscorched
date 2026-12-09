import gsap from 'gsap'
import {
  useCallback,
  useRef,
  type AnchorHTMLAttributes,
  type PointerEvent,
  type ReactNode,
} from 'react'
import { Link, type LinkProps } from 'react-router-dom'
import { usePrefersReducedMotion } from '../hooks/usePrefersReducedMotion'

/** Cobble letter-hover squash: scaleX 1.25 / scaleY 0.72 → 1 with elastic.out(1, 0.28). */
const ELASTIC_SETTLE_EASE = 'elastic.out(1,0.28)'
const ELASTIC_SETTLE_DURATION = 0.9
const FINE_POINTER_QUERY = '(pointer: fine)'

type MagneticShared = {
  className?: string
  children: ReactNode
  strength?: number
  /** Cobble-style elastic squash on fine-pointer enter. Default true. */
  elasticSettle?: boolean
}

type MagneticAnchorProps = MagneticShared &
  Omit<AnchorHTMLAttributes<HTMLAnchorElement>, 'className' | 'children'> & {
    as?: 'a'
    href: string
  }

type MagneticLinkProps = MagneticShared &
  Omit<LinkProps, 'className' | 'children'> & {
    as: 'link'
  }

type MagneticButtonProps = MagneticAnchorProps | MagneticLinkProps

function prefersFinePointer(): boolean {
  return typeof window !== 'undefined' && window.matchMedia(FINE_POINTER_QUERY).matches
}

/** Mute CSS transform transitions on .btn so GSAP Cobble elastic is not CSS-smoothed. */
function muteCssTransformTransition(el: HTMLElement) {
  el.style.transitionProperty = 'background, color, border-color, box-shadow'
}

function useMagneticHandlers(
  strength: number,
  reducedMotion: boolean,
  elasticSettle: boolean,
) {
  const rootRef = useRef<HTMLAnchorElement>(null)

  const onEnter = useCallback(
    (_event: PointerEvent<HTMLAnchorElement>) => {
      if (reducedMotion || !elasticSettle || !rootRef.current || !prefersFinePointer()) {
        return
      }
      const el = rootRef.current
      muteCssTransformTransition(el)
      // Cobble letter hover: squash then elastic settle. Only touches scaleX/scaleY.
      gsap.fromTo(
        el,
        { scaleX: 1.25, scaleY: 0.72 },
        {
          scaleX: 1,
          scaleY: 1,
          duration: ELASTIC_SETTLE_DURATION,
          ease: ELASTIC_SETTLE_EASE,
          overwrite: 'auto',
        },
      )
    },
    [elasticSettle, reducedMotion],
  )

  const onMove = useCallback(
    (event: PointerEvent<HTMLAnchorElement>) => {
      if (reducedMotion || !rootRef.current || !prefersFinePointer()) {
        return
      }
      const el = rootRef.current
      muteCssTransformTransition(el)
      const rect = el.getBoundingClientRect()
      const x = event.clientX - rect.left - rect.width / 2
      const y = event.clientY - rect.top - rect.height / 2
      // When elastic settle owns scaleX/scaleY, magnetic pull is translation only so
      // overwrite:'auto' does not kill the Cobble squash tween.
      gsap.to(el, {
        x: x * strength,
        y: y * strength,
        ...(elasticSettle ? {} : { scale: 1.045 }),
        duration: 0.45,
        ease: 'power4.out',
        overwrite: 'auto',
      })
    },
    [elasticSettle, reducedMotion, strength],
  )

  const onLeave = useCallback(() => {
    if (reducedMotion || !rootRef.current) {
      return
    }
    const el = rootRef.current
    muteCssTransformTransition(el)
    gsap.to(el, {
      x: 0,
      y: 0,
      scale: 1,
      scaleX: 1,
      scaleY: 1,
      duration: 0.7,
      ease: 'expo.out',
      overwrite: 'auto',
    })
  }, [reducedMotion])

  return { rootRef, onEnter, onMove, onLeave }
}

export function MagneticButton(props: MagneticButtonProps) {
  const reducedMotion = usePrefersReducedMotion()
  const strength = props.strength ?? 0.28
  const elasticSettle = props.elasticSettle ?? true
  const { rootRef, onEnter, onMove, onLeave } = useMagneticHandlers(
    strength,
    reducedMotion,
    elasticSettle,
  )

  if (props.as === 'link') {
    const {
      as: _as,
      strength: _strength,
      elasticSettle: _elasticSettle,
      className,
      children,
      ...linkProps
    } = props
    return (
      <Link
        {...linkProps}
        ref={rootRef}
        className={className}
        onPointerEnter={onEnter}
        onPointerMove={onMove}
        onPointerLeave={onLeave}
      >
        {children}
      </Link>
    )
  }

  const {
    as: _as,
    strength: _strength,
    elasticSettle: _elasticSettle,
    className,
    children,
    ...anchorProps
  } = props
  return (
    <a
      {...anchorProps}
      ref={rootRef}
      className={className}
      onPointerEnter={onEnter}
      onPointerMove={onMove}
      onPointerLeave={onLeave}
    >
      {children}
    </a>
  )
}
