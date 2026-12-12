/** Mesma normalização da função f_norm do banco: minúsculas, sem acento, espaços únicos. */
export function normalizeName(name: string): string {
  return name
    .normalize("NFD")
    .replace(/\p{Diacritic}/gu, "")
    .toLowerCase()
    .replace(/\s+/g, " ")
    .trim();
}

/** Gera um identificador de URL a partir do nome: "Cabeça Flamejante Colossal" → "cabeca-flamejante-colossal". */
export function slugify(name: string): string {
  return normalizeName(name)
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
}
