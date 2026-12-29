import { expect, test } from "@playwright/test";

test("shows the seeded note", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("listitem")).toHaveText(["Seeded note"]);
});

test("gets a generated secret", () => {
  expect(process.env.SESSION_SECRET).toMatch(/^[0-9a-f]{64}$/);
});
