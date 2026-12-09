export type ThemeId = 'heat-night' | 'glass-noon' | 'oasis-ink' | 'storm-front'

export type ThemeMeta = {
  id: ThemeId
  label: string
  blurb: string
  motion: string
}

export const THEMES: ThemeMeta[] = [
  {
    id: 'heat-night',
    label: 'V1 Heat Night',
    blurb: 'Current copper/sand/amber night desert. Soft heat haze.',
    motion: 'Lenis + expo letter rise + scrubbed beats + magnetic CTAs',
  },
  {
    id: 'glass-noon',
    label: 'V2 Glass Noon',
    blurb: 'Bleached sand, bright noon glare, sharper corners.',
    motion: 'Snappier scrub, crisp snaps, lighter haze',
  },
  {
    id: 'oasis-ink',
    label: 'V3 Oasis Ink',
    blurb: 'Ink-black editorial. Oxide green copper. Quiet craft.',
    motion: 'Slower scrub, pinned feel, soft magnetic pull',
  },
  {
    id: 'storm-front',
    label: 'V4 Storm Front',
    blurb: 'Dust-storm dusk. Heavier parallax, warmer ember accents.',
    motion: 'Multi-layer parallax scrub + delayed CTAs',
  },
]

export function applyTheme(id: ThemeId): void {
  document.documentElement.dataset.theme = id
  try {
    localStorage.setItem('sunscorch-theme', id)
  } catch {
    // ignore private mode
  }
}

export function readStoredTheme(): ThemeId {
  try {
    const raw = localStorage.getItem('sunscorch-theme')
    if (
      raw === 'heat-night' ||
      raw === 'glass-noon' ||
      raw === 'oasis-ink' ||
      raw === 'storm-front'
    ) {
      return raw
    }
  } catch {
    // ignore
  }
  return 'heat-night'
}
