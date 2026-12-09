import { useEffect, useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import { applyTheme, readStoredTheme, type ThemeId } from '../themes'

function parseTheme(value: string | null): ThemeId | null {
  if (
    value === 'heat-night' ||
    value === 'glass-noon' ||
    value === 'oasis-ink' ||
    value === 'storm-front'
  ) {
    return value
  }
  return null
}

export function useTheme(): { theme: ThemeId; setTheme: (id: ThemeId) => void } {
  const [params] = useSearchParams()
  const [theme, setThemeState] = useState<ThemeId>(() => parseTheme(params.get('theme')) ?? readStoredTheme())

  useEffect(() => {
    const fromQuery = parseTheme(params.get('theme'))
    if (fromQuery) {
      setThemeState(fromQuery)
    }
  }, [params])

  useEffect(() => {
    applyTheme(theme)
  }, [theme])

  return {
    theme,
    setTheme: (id: ThemeId) => {
      applyTheme(id)
      setThemeState(id)
    },
  }
}
