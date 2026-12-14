import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

const apiTarget = process.env.KARUM_API_ORIGIN ?? 'http://localhost:5092'

export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    proxy: {
      '/hubs/realtime': { target: apiTarget, changeOrigin: true, ws: true },
      '/api': {
        target: apiTarget,
        changeOrigin: true,
      },
    },
  },
})
