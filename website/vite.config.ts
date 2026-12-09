import { resolve } from 'node:path';
import { defineConfig, type Plugin } from 'vite';
import react from '@vitejs/plugin-react';

// Cloudflare Pages serves shop.html at /shop. Mirror that in dev and preview.
const cleanUrls = (): Plugin => {
  const rewrite = (req: { url?: string }, _res: unknown, next: () => void) => {
    if (req.url && /^\/shop\/?(\?.*)?$/.test(req.url)) req.url = req.url.replace(/^\/shop\/?/, '/shop.html');
    next();
  };
  return {
    name: 'clean-urls',
    configureServer: (s) => { s.middlewares.use(rewrite); },
    configurePreviewServer: (s) => { s.middlewares.use(rewrite); },
  };
};

export default defineConfig({
  plugins: [react(), cleanUrls()],
  build: {
    target: 'es2022',
    // Keep the 3D chunk (three + r3f) separate so first paint stays light.
    chunkSizeWarningLimit: 1000,
    rolldownOptions: {
      input: { main: resolve(import.meta.dirname, 'index.html'), shop: resolve(import.meta.dirname, 'shop.html') },
    },
  },
});
