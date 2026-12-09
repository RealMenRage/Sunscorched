import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { ThemeSwitcher } from '../components/ThemeSwitcher'
import { THEMES, applyTheme, readStoredTheme, type ThemeId } from '../themes'

export function ReviewPage() {
  const [active, setActive] = useState<ThemeId>(() => readStoredTheme())

  useEffect(() => {
    applyTheme(active)
  }, [active])

  const meta = THEMES.find((t) => t.id === active) ?? THEMES[0]

  return (
    <main className="review-page">
      <header className="review-header">
        <p className="review-kicker">Design review</p>
        <h1>Four Sunscorch website versions</h1>
        <p className="review-lede">
          Pick a direction. Live preview uses the same homepage with swapped tokens and motion
          intensity. Figma artboards: Versions page in the Sunscorch Website file.
        </p>
        <p className="review-figma">
          Figma:{' '}
          <a href="https://www.figma.com/design/Gen9ukE9wlRcaOmrWLruTo" target="_blank" rel="noreferrer">
            Sunscorch Website → Versions
          </a>
        </p>
      </header>

      <ThemeSwitcher active={active} onChange={setActive} />

      <section className="review-detail" aria-live="polite">
        <h2>{meta.label}</h2>
        <p>{meta.blurb}</p>
        <p className="review-motion">
          <strong>Motion:</strong> {meta.motion}
        </p>
        <Link className="btn btn-primary" to={`/?theme=${meta.id}`}>
          Open live homepage in this theme
        </Link>
      </section>

      <section className="review-grid" aria-label="Version cards">
        {THEMES.map((theme) => (
          <article key={theme.id} className={`review-card theme-swatch-${theme.id}`}>
            <h3>{theme.label}</h3>
            <p>{theme.blurb}</p>
            <p className="review-motion">{theme.motion}</p>
            <button
              type="button"
              className="btn btn-ghost"
              onClick={() => {
                applyTheme(theme.id)
                setActive(theme.id)
              }}
            >
              Preview
            </button>
          </article>
        ))}
      </section>
    </main>
  )
}
