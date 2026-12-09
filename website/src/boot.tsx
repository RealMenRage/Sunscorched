import { StrictMode, type ComponentType } from 'react';
import { createRoot } from 'react-dom/client';
import '@fontsource/big-shoulders-display/latin-700';
import '@fontsource/big-shoulders-display/latin-900';
import '@fontsource-variable/space-grotesk';
import '@fontsource/saira-stencil-one/latin-400';
import '@fontsource/permanent-marker/latin-400';
import './styles/base.css';
import './styles/theme.css';

// Shared entry for every page (home, shop): fonts, styles, React root.
export function boot(Page: ComponentType) {
  createRoot(document.getElementById('root')!).render(
    <StrictMode>
      <Page />
    </StrictMode>,
  );
}
