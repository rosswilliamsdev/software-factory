/** Trims a title and joins repeated spaces. */
export function cleanTitle(title: string): string {
  return title.trim().replace(/\s+/g, " ");
}
