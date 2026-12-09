import { THEMES, type ThemeId, applyTheme } from '../themes'

type Props = {
  active: ThemeId
  onChange: (id: ThemeId) => void
  compact?: boolean
}

export function ThemeSwitcher({ active, onChange, compact = false }: Props) {
  return (
    <div className={`theme-switcher${compact ? ' theme-switcher-compact' : ''}`} role="group" aria-label="Design versions">
      {THEMES.map((theme) => (
        <button
          key={theme.id}
          type="button"
          className={`theme-chip${active === theme.id ? ' is-active' : ''}`}
          aria-pressed={active === theme.id}
          onClick={() => {
            applyTheme(theme.id)
            onChange(theme.id)
          }}
        >
          <span className="theme-chip-label">{theme.label}</span>
          {!compact ? <span className="theme-chip-blurb">{theme.blurb}</span> : null}
        </button>
      ))}
    </div>
  )
}
