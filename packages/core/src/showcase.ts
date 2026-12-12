/**
 * Textos curtos que a vitrine da Listagem Global mostra abaixo do preço:
 *   "70% abaixo do RAP", "236 vendidos em 24 horas", "125 vendidos em 1 horas",
 *   "Não está no seu índice".
 */
import { parseGameNumber } from "./numbers";

export type ShowcaseNote =
  | { kind: "below_rap"; percent: number }
  | { kind: "above_rap"; percent: number }
  | { kind: "sold"; count: number; hours: number }
  | { kind: "not_in_index" }
  | { kind: "unknown"; text: string };

export function parseShowcaseNote(text: string): ShowcaseNote {
  const t = text.trim();
  let m = /^(\d+(?:[.,]\d+)?)\s*%\s*abaixo do rap$/i.exec(t) ?? /^(\d+(?:[.,]\d+)?)\s*%\s*below rap$/i.exec(t);
  if (m) return { kind: "below_rap", percent: Number(m[1]!.replace(",", ".")) };
  m = /^(\d+(?:[.,]\d+)?)\s*%\s*acima do rap$/i.exec(t) ?? /^(\d+(?:[.,]\d+)?)\s*%\s*above rap$/i.exec(t);
  if (m) return { kind: "above_rap", percent: Number(m[1]!.replace(",", ".")) };
  m = /^([\d.,]+[kmb]?)\s*vendidos em\s*(\d+)\s*horas?$/i.exec(t) ?? /^([\d.,]+[kmb]?)\s*sold in\s*(\d+)\s*hours?$/i.exec(t);
  if (m) {
    const count = parseGameNumber(m[1]!);
    if (count !== null) return { kind: "sold", count, hours: Number(m[2]) };
  }
  if (/^n[aã]o est[aá] no seu [ií]ndice$/i.test(t) || /^not in your index$/i.test(t)) return { kind: "not_in_index" };
  return { kind: "unknown", text: t };
}
