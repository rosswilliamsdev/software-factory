import { expect, it } from "vitest";

// Skips a test on purpose, for the self-test
it("runs", () => {
  expect(true).toBe(true);
});

it.skip("is skipped", () => {
  expect(true).toBe(false);
});
