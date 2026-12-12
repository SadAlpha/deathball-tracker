import { describe, expect, it } from "vitest";
import {
  formatCompact,
  normalizeName,
  parseGameNumber,
  parseGems,
  parseQuantity,
  parseShowcaseNote,
  sameKnownVariant,
  slugify,
  UNKNOWN_VARIANT,
  unitPrice,
  validateListing,
} from "../src";

// Todos os valores abaixo foram lidos dos vídeos do Trading Hall (12/12/2026).
describe("parseGameNumber", () => {
  it.each([
    ["34,000,000", 34_000_000],
    ["34.000.000", 34_000_000],
    ["1,000,000,000", 1_000_000_000],
    ["300,000,000", 300_000_000],
    ["20,677", 20_677],
    ["99", 99],
    ["34M", 34_000_000],
    ["38.99M", 38_990_000],
    ["38,99M", 38_990_000],
    ["35.05M", 35_050_000],
    ["2.13M", 2_130_000],
    ["1.01B", 1_010_000_000],
    ["6B", 6_000_000_000],
    ["500K", 500_000],
    ["4.95K", 4_950],
    ["183.87K", 183_870],
    ["1.01K", 1_010],
    [" 9,500,000 ", 9_500_000],
  ])("%s → %d", (text, expected) => {
    expect(parseGameNumber(text)).toBe(expected);
  });

  it.each(["", "abc", "1,00,000", "1.000,000", "1.5", "M", "12,34"])("rejeita %j", (text) => {
    expect(parseGameNumber(text)).toBeNull();
  });

  it("aceita null e undefined", () => {
    expect(parseGameNumber(null)).toBeNull();
    expect(parseGameNumber(undefined)).toBeNull();
  });
});

describe("parseGems", () => {
  it("recusa preço zero", () => {
    expect(parseGems("0")).toBeNull();
    expect(parseGems("1,499,000")).toBe(1_499_000);
  });
});

describe("parseQuantity", () => {
  it.each([
    ["15x", 15],
    ["x4", 4],
    ["x2", 2],
    ["1x", 1],
    ["1x Listados", 1],
    ["4", 4],
  ])("%s → %d", (text, expected) => {
    expect(parseQuantity(text)).toBe(expected);
  });
  it.each(["", "0x", "x", "dois"])("rejeita %j", (text) => {
    expect(parseQuantity(text)).toBeNull();
  });
});

describe("formatCompact", () => {
  it.each([
    [38_990_000, "38.99M"],
    [34_000_000, "34M"],
    [1_010_000_000, "1.01B"],
    [4_950, "4.95K"],
    [999, "999"],
    [1_999_999, "1.99M"],
  ])("%d → %s", (value, expected) => {
    expect(formatCompact(value)).toBe(expected);
  });
});

describe("preço por unidade e lotes", () => {
  it("lote de 15x por 300M custa 20M por unidade", () => {
    expect(unitPrice(300_000_000, 15)).toBe(20_000_000);
  });
  it("não divide por zero", () => {
    expect(() => unitPrice(10, 0)).toThrow();
  });
  it("valida o anúncio", () => {
    const ok = { channel: "booth" as const, itemId: 1, quantity: 15, totalPrice: 300_000_000, variant: UNKNOWN_VARIANT };
    expect(validateListing(ok)).toEqual([]);
    expect(validateListing({ ...ok, quantity: 0 })).toHaveLength(1);
    expect(validateListing({ ...ok, totalPrice: 1.5 })).toHaveLength(1);
    expect(validateListing({ ...ok, variant: { ...UNKNOWN_VARIANT, attachmentIds: [1, 2, 3, 4, 5, 6] } })).toHaveLength(1);
  });
});

describe("comparação de variantes", () => {
  const s = { ...UNKNOWN_VARIANT, grade: "S" as const, shiny: true };
  it("compara só variantes conhecidas e iguais", () => {
    expect(sameKnownVariant(s, { ...s })).toBe(true);
    expect(sameKnownVariant(s, { ...s, grade: "A" })).toBe(false);
    expect(sameKnownVariant(s, UNKNOWN_VARIANT)).toBe(false);
    expect(sameKnownVariant(UNKNOWN_VARIANT, UNKNOWN_VARIANT)).toBe(false);
  });
});

describe("notas da vitrine", () => {
  it.each([
    ["70% abaixo do RAP", { kind: "below_rap", percent: 70 }],
    ["83% abaixo do RAP", { kind: "below_rap", percent: 83 }],
    ["236 vendidos em 24 horas", { kind: "sold", count: 236, hours: 24 }],
    ["125 vendidos em 1 horas", { kind: "sold", count: 125, hours: 1 }],
    ["Não está no seu índice", { kind: "not_in_index" }],
    ["Nao esta no seu indice", { kind: "not_in_index" }],
    ["algo novo", { kind: "unknown", text: "algo novo" }],
  ])("%s", (text, expected) => {
    expect(parseShowcaseNote(text)).toEqual(expected);
  });
});

describe("nomes", () => {
  it("normaliza como o banco", () => {
    expect(normalizeName("  Cabeça   Flamejante COLOSSAL ")).toBe("cabeca flamejante colossal");
    expect(normalizeName("Lótus do Esquecimento")).toBe("lotus do esquecimento");
  });
  it("gera slug", () => {
    expect(slugify("Fornecedores de DB")).toBe("fornecedores-de-db");
    expect(slugify("Dália de Cristal")).toBe("dalia-de-cristal");
  });
});
