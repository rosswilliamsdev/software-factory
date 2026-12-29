import { expect, it } from "vitest";
import { cleanTitle } from "@/lib/clean-title";

it("trims a title and joins repeated spaces", () => {
  expect(cleanTitle("  My   note ")).toBe("My note");
});
