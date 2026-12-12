import { createClient } from "@supabase/supabase-js";

// Endereço e chave PÚBLICA do projeto. A chave pública foi feita para ficar no site:
// o que cada pessoa pode ler ou gravar é decidido pelas regras de acesso (RLS) do banco.
const url = import.meta.env.VITE_SUPABASE_URL as string | undefined;
const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY as string | undefined;

export const supabaseConfigured = Boolean(url && key);

export const supabase = createClient(url ?? "http://localhost", key ?? "missing", {
  auth: { persistSession: true, autoRefreshToken: true },
});
