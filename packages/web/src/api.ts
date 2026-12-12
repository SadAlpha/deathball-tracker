import { supabase } from "./supabase";

export type Grade = "base" | "A" | "A+" | "S";
export type Channel = "global_listing" | "booth" | "locate";
export type ListingStatus = "recent" | "unconfirmed" | "gone" | "sold_reported";

export interface ItemName {
  lang: "pt" | "en";
  name: string;
  kind: "official" | "game_translation" | "community_alias";
}

export interface Item {
  id: number;
  slug: string;
  category_code: string;
  rarity_code: string;
  limited_date: string | null;
  item_name: ItemName[];
  rarity: { label_pt: string; sort_rank: number } | null;
  item_category: { label_pt: string } | null;
}

export interface ItemStat {
  id: number;
  observed_at: string;
  grade: Grade | null;
  shiny: boolean | null;
  rap: number | null;
  existing_count: number | null;
  sold_24h: number | null;
  showcase_price: number | null;
}

export interface Listing {
  id: number;
  channel: Channel;
  side: "sell" | "buy";
  item_id: number;
  seller_id: number | null;
  server_id: number | null;
  grade: Grade | null;
  shiny: boolean | null;
  legacy: boolean | null;
  counter_value: number | null;
  quantity: number;
  total_price: number;
  unit_price: number;
  lot_required: boolean;
  first_seen_at: string;
  last_seen_at: string;
  last_confirmed_at: string | null;
  status: ListingStatus;
  seller?: { username: string | null; display_name: string | null } | null;
  server?: { short_code: string } | null;
}

export interface SearchHit {
  item_id: number;
  slug: string;
  matched_name: string;
  lang: string;
  score: number;
}

const ITEM_SELECT = "id, slug, category_code, rarity_code, limited_date, item_name(lang, name, kind), rarity(label_pt, sort_rank), item_category(label_pt)";

function fail(error: { message: string } | null): void {
  if (error) throw new Error(error.message);
}

export async function searchItems(q: string): Promise<SearchHit[]> {
  const { data, error } = await supabase.rpc("search_items", { q, max_results: 20 });
  fail(error);
  return (data ?? []) as SearchHit[];
}

export async function listItems(): Promise<Item[]> {
  const { data, error } = await supabase.from("item").select(ITEM_SELECT).order("slug");
  fail(error);
  return (data ?? []) as unknown as Item[];
}

export async function getItemsByIds(ids: number[]): Promise<Item[]> {
  if (ids.length === 0) return [];
  const { data, error } = await supabase.from("item").select(ITEM_SELECT).in("id", ids);
  fail(error);
  return (data ?? []) as unknown as Item[];
}

export async function getItem(slug: string): Promise<Item | null> {
  const { data, error } = await supabase.from("item").select(ITEM_SELECT).eq("slug", slug).maybeSingle();
  fail(error);
  return (data ?? null) as unknown as Item | null;
}

export async function getItemStats(itemId: number): Promise<ItemStat[]> {
  const { data, error } = await supabase
    .from("item_stat_observation")
    .select("id, observed_at, grade, shiny, rap, existing_count, sold_24h, showcase_price")
    .eq("item_id", itemId)
    .order("observed_at", { ascending: false })
    .limit(50);
  fail(error);
  return (data ?? []) as ItemStat[];
}

export async function getListings(itemId: number): Promise<Listing[]> {
  const { data, error } = await supabase
    .from("listing_with_status")
    .select("*")
    .eq("item_id", itemId)
    .order("unit_price", { ascending: true })
    .limit(200);
  fail(error);
  const listings = (data ?? []) as Listing[];

  const sellerIds = [...new Set(listings.map((l) => l.seller_id).filter((x): x is number => x !== null))];
  const serverIds = [...new Set(listings.map((l) => l.server_id).filter((x): x is number => x !== null))];
  const [sellers, servers] = await Promise.all([
    sellerIds.length ? supabase.from("seller").select("id, username, display_name").in("id", sellerIds) : Promise.resolve({ data: [], error: null }),
    serverIds.length ? supabase.from("server").select("id, short_code").in("id", serverIds) : Promise.resolve({ data: [], error: null }),
  ]);
  fail(sellers.error);
  fail(servers.error);
  const sellerMap = new Map((sellers.data ?? []).map((s: { id: number; username: string | null; display_name: string | null }) => [s.id, s]));
  const serverMap = new Map((servers.data ?? []).map((s: { id: number; short_code: string }) => [s.id, s]));
  return listings.map((l) => ({
    ...l,
    unit_price: Number(l.unit_price),
    seller: l.seller_id !== null ? sellerMap.get(l.seller_id) ?? null : null,
    server: l.server_id !== null ? serverMap.get(l.server_id) ?? null : null,
  }));
}

export interface NewListingInput {
  channel: Channel;
  itemId: number;
  seller: { username?: string; display_name?: string } | null;
  serverCode: string | null;
  grade: Grade | null;
  shiny: boolean | null;
  legacy: boolean | null;
  counterValue: number | null;
  quantity: number;
  totalPrice: number;
  shopReopened: boolean | null;
}

/** Envia um anúncio pela função do banco, que aplica as regras de duplicados e identifica quem enviou. */
export async function submitListing(input: NewListingInput): Promise<number> {
  const listing: Record<string, unknown> = {
    channel: input.channel,
    item_id: input.itemId,
    quantity: input.quantity,
    total_price: input.totalPrice,
    grade: input.grade,
    shiny: input.shiny,
    legacy: input.legacy,
    counter_value: input.counterValue,
  };
  if (input.seller) listing.seller = input.seller;
  if (input.serverCode) listing.server = { short_code: input.serverCode };

  const screen = input.channel === "booth" ? "booth" : input.channel === "locate" ? "locate" : "item_page";
  const { data, error } = await supabase.rpc("record_capture", {
    p_capture: { source: "manual", screen, shop_reopened: input.shopReopened },
    p_listings: [listing],
  });
  fail(error);
  return data as number;
}
