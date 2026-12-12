import { defineConfig } from "vitest/config";
import react from "@vitejs/plugin-react";

// O GitHub Pages publica em https://sadalpha.github.io/deathball-tracker/
export default defineConfig({
  base: "/deathball-tracker/",
  plugins: [react()],
  test: {
    environment: "jsdom",
    globals: true,
  },
});
