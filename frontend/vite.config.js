import { fileURLToPath, URL } from 'node:url'
import path from 'node:path'

import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import vueDevTools from 'vite-plugin-vue-devtools'
import vuetify from 'vite-plugin-vuetify'

const __dirname = fileURLToPath(new URL('.', import.meta.url))

// https://vite.dev/config/
export default defineConfig({
  plugins: [
    vue(),
    vueDevTools(),
    vuetify({ autoImport: true }),
  ],
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
      // Allow dev + production builds to import the Foundry artifact
      // from outside the frontend project root.
      '@ewaste-abi': path.resolve(__dirname, '../out/EWasteTracker.sol/EWasteTracker.json'),
    },
  },

  server: {
    host: '0.0.0.0',
    // Allow Vite to serve files from the workspace root so that
    // src/contracts/abi.js can import directly from out/EWasteTracker.sol/.
    fs: {
      allow: ['..'],
    },
  },
})
