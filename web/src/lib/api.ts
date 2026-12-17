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
  balance: string; // opening balance plus transactions, computed by the database
  archived_at: string | null;
  created_at: string;
};

export class ApiError extends Error {
  constructor(
    public status: number,
    message: string,
  ) {
    super(message);
  }
}

// Text to show a user for a failed API call.
export function errorMessage(err: Error | null): string | undefined {
  if (!err) return undefined;
  return err instanceof ApiError && err.status === 422
    ? "Check the name and the opening balance (at most 2 decimals)."
    : err.message;
}

// Calls the FastAPI backend with the signed-in user's Supabase access token.
// Client-side only: the token comes from the browser session.
export async function apiFetch<T>(
  path: string,
  init: { method?: string; body?: unknown } = {},
): Promise<T> {
  const { data } = await createClient().auth.getSession();
  const token = data.session?.access_token;

  const res = await fetch(`${process.env.NEXT_PUBLIC_API_URL}${path}`, {
    method: init.method,
    headers: {
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(init.body ? { "Content-Type": "application/json" } : {}),
    },
    body: init.body ? JSON.stringify(init.body) : undefined,
  });
  if (!res.ok) {
    // The API explains its own errors in `detail` (a string); validation
    // errors come as a list, which we do not show verbatim.
    const detail = (await res.json().catch(() => null))?.detail;
    throw new ApiError(
      res.status,
      typeof detail === "string" ? detail : `API ${res.status}`,
    );
  }
  return res.json();
}
