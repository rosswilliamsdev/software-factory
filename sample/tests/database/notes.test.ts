import { afterAll, beforeEach, expect, it } from "vitest";
import { prisma } from "@/lib/db";

beforeEach(async () => {
  await prisma.note.deleteMany();
});

afterAll(() => prisma.$disconnect());

it("saves a note", async () => {
  await prisma.note.create({ data: { title: "Saved" } });
  expect(await prisma.note.count({ where: { title: "Saved" } })).toBe(1);
});
