/**
 * Regras do anúncio que o app precisa respeitar antes de enviar ao banco.
 * O banco também verifica tudo isso; aqui é para avisar o usuário no formulário.
 */

export type Grade = "base" | "A" | "A+" | "S";
export type Channel = "global_listing" | "booth" | "locate";

/** null = desconhecido. Nunca preencher por suposição. */
export interface Variant {
  grade: Grade | null;
  shiny: boolean | null;
  legacy: boolean | null;
  counterValue: number | null;
  attachmentIds: number[];
  attachmentsComplete: boolean | null;
}

export interface ListingInput {
  channel: Channel;
  itemId: number;
  quantity: number;
  totalPrice: number;
  variant: Variant;
}

export const UNKNOWN_VARIANT: Variant = {
  grade: null,
  shiny: null,
  legacy: null,
  counterValue: null,
  attachmentIds: [],
  attachmentsComplete: null,
};

/** Preço por unidade de um lote. Um lote de 15x é UM anúncio; a compra é do lote inteiro. */
export function unitPrice(totalPrice: number, quantity: number): number {
  if (!(quantity > 0)) throw new Error("quantidade precisa ser maior que zero");
  return totalPrice / quantity;
}

export function validateListing(l: ListingInput): string[] {
  const errors: string[] = [];
  if (!Number.isSafeInteger(l.quantity) || l.quantity <= 0) errors.push("Quantidade precisa ser um número inteiro maior que zero.");
  if (!Number.isSafeInteger(l.totalPrice) || l.totalPrice <= 0) errors.push("Preço total precisa ser um número inteiro maior que zero.");
  if (l.variant.counterValue !== null && (!Number.isSafeInteger(l.variant.counterValue) || l.variant.counterValue < 0)) {
    errors.push("Contador precisa ser um número inteiro (ou ficar em branco se não aparece).");
  }
  if (l.variant.attachmentIds.length > 5) errors.push("Uma espada tem no máximo 5 acessórios.");
  return errors;
}

/**
 * Dois anúncios só podem ser comparados por preço se a variante conhecida for a mesma.
 * Variantes com campos desconhecidos não são comparáveis com segurança.
 */
export function sameKnownVariant(a: Variant, b: Variant): boolean {
  const known = (v: Variant) => v.grade !== null && v.shiny !== null;
  if (!known(a) || !known(b)) return false;
  return a.grade === b.grade && a.shiny === b.shiny && a.legacy === b.legacy;
}
