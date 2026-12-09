import gsap from 'gsap'
import {
  useCallback,
  useRef,
  type AnchorHTMLAttributes,
  type MouseEvent,
  type ReactNode,
} from 'react'
import { Link, type LinkProps } from 'react-router-dom'
import { usePrefersReducedMotion } from '../hooks/usePrefersReducedMotion'

type MagneticShared = {
  className?: string
  children: ReactNode
  strength?: number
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

function useMagneticHandlers(strength: number, reducedMotion: boolean) {
  const rootRef = useRef<HTMLAnchorElement>(null)

  const onMove = useCallback(
    (event: MouseEvent<HTMLAnchorElement>) => {
      if (reducedMotion || !rootRef.current) {
        return
      }
      const rect = rootRef.current.getBoundingClientRect()
      const x = event.clientX - rect.left - rect.width / 2
      const y = event.clientY - rect.top - rect.height / 2
      gsap.to(rootRef.current, {
        x: x * strength,
        y: y * strength,
        scale: 1.045,
        duration: 0.45,
        ease: 'power4.out',
        overwrite: 'auto',
      })
    },
    [reducedMotion, strength],
  )

  const onLeave = useCallback(() => {
    if (reducedMotion || !rootRef.current) {
      return
    }
    gsap.to(rootRef.current, {
      x: 0,
      y: 0,
      scale: 1,
      duration: 0.7,
      ease: 'expo.out',
      overwrite: 'auto',
    })
  }, [reducedMotion])

  return { rootRef, onMove, onLeave }
}

export function MagneticButton(props: MagneticButtonProps) {
  const reducedMotion = usePrefersReducedMotion()
  const strength = props.strength ?? 0.28
  const { rootRef, onMove, onLeave } = useMagneticHandlers(strength, reducedMotion)

  if (props.as === 'link') {
    const { as: _as, strength: _strength, className, children, ...linkProps } = props
    return (
      <Link
        {...linkProps}
        ref={rootRef}
        className={className}
        onMouseMove={onMove}
        onMouseLeave={onLeave}
      >
        {children}
      </Link>
    )
  }

  const { as: _as, strength: _strength, className, children, ...anchorProps } = props
  return (
    <a
      {...anchorProps}
      ref={rootRef}
      className={className}
      onMouseMove={onMove}
      onMouseLeave={onLeave}
    >
      {children}
    </a>
  )
}
