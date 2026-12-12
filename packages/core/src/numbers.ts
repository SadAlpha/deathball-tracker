/**
 * Leitura dos números como o Deathball os mostra.
 *
 * O jogo usa dois formatos:
 *   - completo, com separador de milhar: "34,000,000"  (às vezes "34.000.000")
 *   - compacto, com sufixo: "38.99M", "1.01B", "500K", "4.95K"
 * Preços em gems são sempre inteiros.
 */

const SUFFIX: Record<string, number> = { k: 1e3, m: 1e6, b: 1e9, t: 1e12 };

/** Converte um número do jogo em inteiro. Devolve null quando o texto não é um número válido. */
export function parseGameNumber(input: string | null | undefined): number | null {
  if (input == null) return null;
  const text = input.replace(/[\s ]/g, "").replace(/^[^\d]+/, "");
  if (text === "") return null;

  const compact = /^(\d+(?:[.,]\d+)?)([kmbt])$/i.exec(text);
  if (compact) {
    const [, num, suffix] = compact;
    const value = Number(num!.replace(",", ".")) * SUFFIX[suffix!.toLowerCase()]!;
    return finiteInteger(Math.round(value));
  }

  // Formato completo: só dígitos, ou grupos de 3 separados por vírgula OU ponto (não misturados).
  if (/^\d+$/.test(text)) return finiteInteger(Number(text));
  const grouped = /^\d{1,3}(?:([.,])\d{3})(?:\1\d{3})*$/.exec(text);
  if (grouped) return finiteInteger(Number(text.replace(/[.,]/g, "")));

  return null;
}

/** Igual a parseGameNumber, mas para preço: precisa ser maior que zero. */
export function parseGems(input: string | null | undefined): number | null {
  const n = parseGameNumber(input);
  return n !== null && n > 0 ? n : null;
}

/** Quantidade de um anúncio: "15x", "x4", "1x Listados", "4". */
export function parseQuantity(input: string | null | undefined): number | null {
  if (input == null) return null;
  const m = /(?:^|\s)(?:x\s*(\d+)|(\d+)\s*x)(?:\s|$)|^\s*(\d+)\s*$/i.exec(input.trim());
  if (!m) return null;
  const n = Number(m[1] ?? m[2] ?? m[3]);
  return Number.isSafeInteger(n) && n > 0 ? n : null;
}

/** Formata um valor como o jogo faz no modo compacto: 38990000 → "38.99M". */
export function formatCompact(value: number): string {
  const abs = Math.abs(value);
  const units: [number, string][] = [[1e12, "T"], [1e9, "B"], [1e6, "M"], [1e3, "K"]];
  for (const [size, suffix] of units) {
    if (abs >= size) {
      const scaled = Math.floor((value / size) * 100) / 100; // trunca, como o jogo
      return `${trimZeros(scaled.toFixed(2))}${suffix}`;
    }
  }
  return String(Math.round(value));
}

function trimZeros(s: string): string {
  return s.includes(".") ? s.replace(/\.?0+$/, "") : s;
}

function finiteInteger(n: number): number | null {
  return Number.isSafeInteger(n) ? n : null;
}
