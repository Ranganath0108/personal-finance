import { createClient } from "@/lib/supabase/client";

// ponytail: response types are written by hand. Generate them from
// api/openapi.json (openapi-typescript) once there are more than a few endpoints.
export type Me = {
  id: string;
  email: string | null;
  display_name: string | null;
};

export type AccountType = "bank" | "cash" | "credit_card" | "wallet";
// Money arrives as a string ("1000.50") so it never passes through a float.
export type Account = {
  id: string;
  name: string;
  type: AccountType;
  opening_balance: string;
  archived_at: string | null;
  created_at: string;
};

// Calls the FastAPI backend with the signed-in user's Supabase access token.
// Client-side only: the token comes from the browser session.
export async function apiFetch<T>(path: string): Promise<T> {
  const { data } = await createClient().auth.getSession();
  const token = data.session?.access_token;

  const res = await fetch(`${process.env.NEXT_PUBLIC_API_URL}${path}`, {
    headers: token ? { Authorization: `Bearer ${token}` } : {},
  });
  if (!res.ok) throw new Error(`API ${res.status} on ${path}`);
  return res.json();
}
