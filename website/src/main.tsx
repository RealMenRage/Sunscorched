import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import '@fontsource/big-shoulders-display/latin-700';
import '@fontsource/big-shoulders-display/latin-900';
import '@fontsource-variable/space-grotesk';
import '@fontsource/saira-stencil-one/latin-400';
import '@fontsource/permanent-marker/latin-400';
import './styles/base.css';
import './styles/variant-a.css';
import './styles/variant-b.css';
import './styles/variant-c.css';
import './styles/variant-d.css';
import App from './App';

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
);
