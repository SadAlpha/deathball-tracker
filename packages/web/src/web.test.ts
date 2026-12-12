import { describe, expect, it } from "vitest";
import { href, parseRoute } from "./router";
import { gems, gemsShort, timeAgo, variantLabel } from "./labels";

describe("rotas", () => {
  it.each([
    ["", { name: "home", q: "" }],
    ["#/", { name: "home", q: "" }],
    ["#/?q=engolir", { name: "home", q: "engolir" }],
    ["#/item/fornecedores-de-db", { name: "item", slug: "fornecedores-de-db" }],
    ["#/novo", { name: "new", slug: null }],
    ["#/novo?item=engolir", { name: "new", slug: "engolir" }],
    ["#/qualquer", { name: "notfound" }],
  ])("%s", (hash, expected) => {
    expect(parseRoute(hash)).toEqual(expected);
  });

  it("ida e volta", () => {
    for (const r of [
      { name: "home", q: "cabeça flamejante" },
      { name: "item", slug: "dalia-de-cristal" },
      { name: "new", slug: "engolir" },
    ] as const) {
      expect(parseRoute(href(r))).toEqual(r);
    }
  });
});

describe("textos", () => {
  it("variante desconhecida aparece com ?", () => {
    expect(variantLabel({ grade: null, shiny: null })).toBe("Grau ? · Shiny?");
    expect(variantLabel({ grade: "S", shiny: true, legacy: true })).toBe("Grau S · Shiny · Legacy");
    expect(variantLabel({ grade: "base", shiny: false })).toBe("Base · Normal");
  });
  it("gems", () => {
    expect(gemsShort(38_990_000)).toBe("38.99M");
    expect(gemsShort(null)).toBe("—");
    expect(gems(34_000_000)).toBe("34.000.000 (34M)");
  });
  it("tempo relativo", () => {
    const now = new Date("2026-12-12T16:00:00Z");
    expect(timeAgo("2026-12-12T15:54:00Z", now)).toBe("há 6 min");
    expect(timeAgo("2026-12-12T13:00:00Z", now)).toBe("há 3 h");
    expect(timeAgo("2026-12-10T16:00:00Z", now)).toBe("há 2 dias");
  });
});
