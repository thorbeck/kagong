import { defineConfig } from 'vite';

export default defineConfig({
  test: {
    environment: 'node',
    include: ['src/presentation/report/**/*.test.ts', 'src/presentation/app/**/*.test.ts']
  }
});
