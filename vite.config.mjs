import { defineConfig } from "vite";
import { respoCssPlugin } from "./.calcit/modules/respo.calcit/vite-plugin-respo-css.mjs";

// Caps links exact published sources outside the app; resolve their CSS npm
// imports through this consumer, without modifying the shared module cache.
export default defineConfig({
  plugins: [respoCssPlugin()],
  resolve: { preserveSymlinks: true },
});
