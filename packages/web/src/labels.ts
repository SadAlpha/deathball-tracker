import { formatCompact } from "@dbt/core";
import type { Channel, Grade, Item, ListingStatus } from "./api";

export const CHANNEL_LABEL: Record<Channel, string> = {
  global_listing: "Listagem Global",
  booth: "Estande",
  locate: "Localizar",
};

export const STATUS_LABEL: Record<ListingStatus, string> = {
  recent: "Confirmado nas últimas 24h",
  unconfirmed: "Sem confirmação recente",
  gone: "Sumiu",
  sold_reported: "Vendido (relatado)",
};

export function gradeLabel(g: Grade | null): string {
  if (g === null) return "Grau ?";
  return g === "base" ? "Base" : `Grau ${g}`;
}

export function triLabel(v: boolean | null, yes: string, no: string): string {
  return v === null ? `${yes}?` : v ? yes : no;
}

export function variantLabel(v: { grade: Grade | null; shiny: boolean | null; legacy?: boolean | null }): string {
  const parts = [gradeLabel(v.grade), triLabel(v.shiny, "Shiny", "Normal")];
  if (v.legacy) parts.push("Legacy");
  return parts.join(" · ");
}

/** Gems no formato completo (34.000.000) com o compacto ao lado (34M). */
export function gems(n: number | null | undefined): string {
  if (n === null || n === undefined) return "—";
  const full = Math.round(n).toLocaleString("pt-BR");
  return n >= 1000 ? `${full} (${formatCompact(n)})` : full;
}

export function gemsShort(n: number | null | undefined): string {
  if (n === null || n === undefined) return "—";
  return n >= 1000 ? formatCompact(n) : String(Math.round(n));
}

export function namePt(item: Item): string {
  return item.item_name.find((n) => n.lang === "pt")?.name ?? item.item_name[0]?.name ?? item.slug;
}

export function nameEn(item: Item): string | null {
  return item.item_name.find((n) => n.lang === "en")?.name ?? null;
}

export function timeAgo(iso: string, now: Date = new Date()): string {
  const s = Math.max(0, (now.getTime() - new Date(iso).getTime()) / 1000);
  if (s < 60) return "agora";
  if (s < 3600) return `há ${Math.floor(s / 60)} min`;
  if (s < 86400) return `há ${Math.floor(s / 3600)} h`;
  const d = Math.floor(s / 86400);
  return d === 1 ? "há 1 dia" : `há ${d} dias`;
}

export const RARITY_CLASS: Record<string, string> = {
  common: "r-common",
  rare: "r-rare",
  legendary: "r-legendary",
  divine: "r-divine",
  mythic: "r-mythic",
  secret: "r-secret",
  unknown: "r-unknown",
};
