import { expect, it } from "vitest";

// Fails on purpose, for the self-test
it("fails", () => {
  expect(true).toBe(false);
});
