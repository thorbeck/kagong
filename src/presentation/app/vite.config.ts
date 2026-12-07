import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';

const projectDirectory = fileURLToPath(new URL('.', import.meta.url));

export default defineConfig({
  root: projectDirectory,
  publicDir: false,
  server: {
    host: '127.0.0.1',
    port: 1420,
    strictPort: true
  },
  build: {
    // Embla derives custom-element names from constructor names at runtime.
    minify: false,
    outDir: resolve(projectDirectory, 'dist'),
    emptyOutDir: true
  }
});
