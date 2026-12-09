import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import '@fontsource/syne/600.css'
import '@fontsource/syne/700.css'
import '@fontsource/syne/800.css'
import '@fontsource/manrope/400.css'
import '@fontsource/manrope/700.css'
import 'lenis/dist/lenis.css'
import './index.css'
import App from './App'

const root = document.getElementById('root')
if (!root) {
  throw new Error('Root element #root not found')
}

createRoot(root).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
