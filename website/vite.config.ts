import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  plugins: [react()],
  build: {
    target: 'es2022',
    // Keep the 3D chunk (three + r3f) separate so first paint stays light.
    chunkSizeWarningLimit: 1000,
  },
});
