import { prisma } from "../lib/db";

async function main() {
  await prisma.note.create({ data: { title: "  Seeded note " } });
}

main().finally(() => prisma.$disconnect());
