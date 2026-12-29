import { expect, test } from "@playwright/test";

// Fails on purpose, for the self-test
test("fails", () => {
  expect(true).toBe(false);
});
