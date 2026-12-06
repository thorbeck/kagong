import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';

const projectDirectory = fileURLToPath(new URL('.', import.meta.url));

export default defineConfig({
  root: projectDirectory,
  publicDir: false,
  build: {
    minify: false,
    outDir: resolve(projectDirectory, 'dist'),
    emptyOutDir: true,
    lib: {
      entry: resolve(projectDirectory, 'report.ts'),
      name: 'KagongReport',
      formats: ['iife'],
      fileName: () => 'kagong-report.iife.js'
    },
    rollupOptions: {
      output: {
        inlineDynamicImports: true
      }
    }
  }
});
