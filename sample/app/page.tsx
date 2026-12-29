import { cleanTitle } from "@/lib/clean-title";
import { prisma } from "@/lib/db";

export const dynamic = "force-dynamic";

export default async function Page() {
  const notes = await prisma.note.findMany({ orderBy: { createdAt: "asc" } });

  return (
    <main>
      <h1>Notes</h1>
      <ul>
        {notes.map((note) => (
          <li key={note.id}>{cleanTitle(note.title)}</li>
        ))}
      </ul>
    </main>
  );
}
