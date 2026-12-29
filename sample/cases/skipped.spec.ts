import { expect, test } from "@playwright/test";

// Skips a test on purpose, for the self-test
test("runs", () => {
  expect(true).toBe(true);
});

test.skip("is skipped", () => {
  expect(true).toBe(false);
});
