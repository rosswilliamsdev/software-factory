import { defineConfig } from "@playwright/test";

const url = `http://localhost:${process.env.PORT ?? 3000}`;

export default defineConfig({
  testMatch: "{tests,cases}/**/*.spec.ts",
  forbidOnly: !!process.env.CI,
  use: { baseURL: url },
  webServer: {
    command: "npm run build && npm run start",
    url,
    timeout: 120_000,
  },
});
